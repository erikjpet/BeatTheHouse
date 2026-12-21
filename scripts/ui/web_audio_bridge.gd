class_name WebAudioBridge
extends RefCounted

# JavaScript/WebAudio bridge for unlock, prewarm, one-shots, loops, and music
# stems; native builds safely report the bridge as unavailable.

static var _ensured := false
static var _bridge_interface: Variant = null
static var _last_music_payload_key := ""
static var _last_music_mix_keys: Dictionary = {}
static var _last_music_mix_msec: Dictionary = {}
static var _registered_pcm_keys: Dictionary = {}
static var _active_music_groups: Dictionary = {}
static var _last_bus_levels_key := ""
static var _call_counts: Dictionary = {}
static var _payload_bytes := 0
static var _preencoded_payload_hits := 0
static var _synchronous_payload_encodes := 0
static var _shared_pcm_owner_bytes := 0
static var _shared_pcm_budget_bytes := 64 * 1024 * 1024
static var _bridge_pcm_budget_bytes := 64 * 1024 * 1024

const WEB_AUDIO_VERSION := 19
const WEB_PCM_CACHE_BUDGET_BYTES := 64 * 1024 * 1024
const WEB_AUDIO_MIN_BUFFER_SAMPLE_RATE := 3000
const PCM_BASE64_META: StringName = &"_bth_web_pcm_base64"
const WEB_MASTER_GAIN := 0.72
const WEB_OUTPUT_GAIN := 0.92
const WEB_HIGHPASS_HZ := 38.0
const WEB_COMPRESSOR_THRESHOLD_DB := -6.0
const WEB_COMPRESSOR_RATIO := 3.0
const WEB_SFX_MAX_GAIN := 1.25
const WEB_AUDIO_BRIDGE_ENABLED := true
const WEB_MUSIC_MIX_MIN_INTERVAL_MSEC := 140
const WEB_MUSIC_STEM_ROLES := ["pad", "bass", "bass_dark", "lead", "drums_low", "drums_high", "drums_high_double", "tension", "texture"]

const WEB_AUDIO_SCRIPT := """
(function () {
	var BRIDGE_VERSION = 19;
	var PCM_BUDGET_BYTES = 67108864;
	if (window.BTHWebAudio && window.BTHWebAudio.version === BRIDGE_VERSION) {
		return true;
	}
	if (window.BTHWebAudio && window.BTHWebAudio.stopAll) {
		try {
			window.BTHWebAudio.stopAll();
		} catch (_error) {
		}
	} else if (window.BTHWebAudio && window.BTHWebAudio.stopMusic) {
		try {
			window.BTHWebAudio.stopMusic();
		} catch (_error) {
		}
	}
	function clamp(value, minValue, maxValue) {
		return Math.max(minValue, Math.min(maxValue, value));
	}
	function dbToGain(db) {
		return Math.pow(10, clamp(Number(db || 0), -80, 12) / 20);
	}
	function stopNode(node) {
		if (!node) {
			return;
		}
		try {
			node.stop();
		} catch (_error) {
		}
		try {
			node.disconnect();
		} catch (_error) {
		}
	}
	function base64ToBytes(data) {
		var encoded = String(data || "");
		if (typeof Uint8Array.fromBase64 === "function") {
			return Uint8Array.fromBase64(encoded);
		}
		var binary = window.atob(encoded);
		var bytes = new Uint8Array(binary.length);
		for (var index = 0; index < binary.length; index += 1) {
			bytes[index] = binary.charCodeAt(index) & 255;
		}
		return bytes;
	}
	function bufferPower(buffer) {
		var samples = buffer.getChannelData(0), sum = 0, count = 0;
		for (var i = 0; i < samples.length; i += 97) {
			sum += samples[i] * samples[i];
			count++;
		}
		return sum / Math.max(1, count);
	}
	// Each cue owns just one bar and its release. All parts use the
	// same AudioContext deadline, independent of the room fader updates.
	function cueLayer(bridge, group, role, bar, when) {
		var key = group.layerKeys[role];
		if (!key) return;
		var info = bridge.pcmMeta[key], ctx = bridge.ctx;
		var cue = info.cues[bar % info.cues.length];
		var buffer = decodeBthImaAdpcm({packed: bridge.pcmBuffers[key], cue: cue}, ctx);
		var src = ctx.createBufferSource();
		src.buffer = buffer;
		src.connect(group.layers[role]);
		info.bytes += buffer.length * 4;
		bridge.evictPcm([]);
		group.notes.set(src, bar);
		src.onended = function () {
			if (group.notes.delete(src)) info.bytes -= buffer.length * 4;
			src.disconnect();
		};
		var start = Math.max(when, ctx.currentTime);
		src.start(start, start - when);
	}
	function cancelNotes(group, bar) {
		group.notes.forEach(function (index, src) {
			if (bar === undefined || index === bar) {
				src.onended();
				src.onended = null;
				stopNode(src);
			}
		});
	}
	// Parallel, phase-aligned paths let a state fade in without rebuilding a
	// running graph. The dry path is the only audible path in calm play.
	function connectArrangement(ctx, group, output, states, neutral, roomDrive) {
		var input = group.input, gains = group.gains;
		var beat = group.duration / (group.bars * 4);
		var parts = Object.keys(neutral).filter(function (role) { return group.sources[role]; });
		var data = parts.map(function (role) { return group.sources[role].buffer.getChannelData(0); });
		var power = 0, count = 0;
		// Measure all roles at the same song position even with mixed rates.
		var frames = Math.min.apply(null, data.map(function (samples) { return samples.length; }));
		var steps = data.map(function (samples) { return samples.length / frames; });
		for (var i = 0; i < frames; i += 97) {
			var sample = 0;
			for (var j = 0; j < parts.length; j++) sample += data[j][i * steps[j]] * neutral[parts[j]];
			power += sample * sample;
			count++;
		}
		group.power.calm = power / Math.max(1, count);
		group.fx = {};
		group.trim = {};
		group.modulators = [];
		// The browser smooths the 44.1 kHz waveform when converting it
		// to the device rate. Correct the measured roll-off above 10 kHz
		// only for the restored room mix, never for SFX or authored tracks.
		if (group.sources.pad.buffer.sampleRate === 44100 && ctx.sampleRate > 44100) {
			var shelf = ctx.createBiquadFilter();
			shelf.type = "highshelf";
			shelf.frequency.value = 10000;
			shelf.gain.value = 3.3;
			shelf.connect(output);
			group.resampleShelf = shelf;
			output = shelf;
		}
		function gain(from, value) {
			var node = ctx.createGain();
			node.gain.value = value;
			from.connect(node);
			return node;
		}
		function filter(from, type, hz) {
			var node = ctx.createBiquadFilter();
			node.type = type;
			node.frequency.value = hz;
			node.Q.value = -3.0103;
			from.connect(node);
			return node;
		}
		function delay(from, seconds) {
			var node = ctx.createDelay(4);
			node.delayTime.value = seconds;
			from.connect(node);
			return node;
		}
		function send(state, signal) {
			var fader = gain(signal, state === "calm" ? 1 : 0);
			fader.connect(output);
			group.fx[state] = fader;
			group.trim[state] = Math.pow(10, Number(states[state].web_trim_db || 0) / 20);
		}
		function drive(strength) {
			var node = ctx.createWaveShaper();
			var curve = new Float32Array(8193);
			var scale = Math.max(0.001, Math.sqrt(group.power.calm) / 0.11);
			for (var i = 0; i < curve.length; i++) {
				var x = (i / (curve.length - 1) * 2 - 1) / scale;
				// Keep the small-signal gain at unity. Balance follows the effect.
				curve[i] = Math.tanh(x * strength) * scale / strength;
			}
			node.curve = curve;
			input.connect(node);
			return node;
		}
		function echo(signal, fx, taps) {
			var sum = gain(signal, 1);
			for (var n = 0; n < taps; n++) {
				var tap = delay(signal, beat * fx.echo_beats * (n + 1));
				gain(tap, fx.echo_wet * Math.pow(fx.echo_feedback, n)).connect(sum);
			}
			return sum;
		}
		// Add the room return before the state drive and pump. Reuse the
		// running sources, so the room and dry mix cannot drift apart.
		var clip = ctx.createWaveShaper();
		var curve = new Float32Array(8193);
		for (var i = 0; i < curve.length; i++) {
			var sample = 2 * i / (curve.length - 1) - 1;
			curve[i] = Math.sign(sample) * Math.pow(Math.abs(sample), 1.0001 - roomDrive);
		}
		clip.curve = curve;
		group.roomIn = ctx.createGain();
		group.roomIn.connect(clip);
		group.roomOut = gain(clip, 0);
		group.roomOut.connect(input);
		group.roomPost = dbToGain(-4 * roomDrive);
		group.roomTaps = {};
		for (var role of parts) {
			var tap = gain(group.sources[role], 0);
			tap.connect(group.roomIn);
			group.roomTaps[role] = tap;
		}

		send("calm", input);
		send("heat", drive(1.6));
		send("heatmax", drive(2.6));
		var watch = states.watched.fx;
		send("watched", filter(filter(input, "highpass", watch.high_pass_hz), "lowpass", watch.low_pass_hz));

		var drunk = states.drunk.fx;
		gains.lead.disconnect();
		group.leadDry = gain(gains.lead, 1);
		group.leadLate = gain(delay(gains.lead, beat * drunk.lead_late_beats), 0);
		group.leadDry.connect(input);
		group.leadLate.connect(input);
		var muffled = filter(input, "lowpass", drunk.low_pass_hz);
		var chorus = delay(muffled, 0.010);
		var lfo = ctx.createOscillator();
		lfo.frequency.value = 0.6;
		gain(lfo, 0.004).connect(chorus.delayTime);
		group.modulators.push(lfo);
		var wash = ctx.createGain();
		gain(muffled, 0.7).connect(wash);
		gain(chorus, 0.5).connect(wash);
		send("drunk", echo(wash, drunk, 3));

		// The kick and two off-beat toms retrigger the c06 recovery curve.
		var pump = ctx.createBufferSource();
		pump.buffer = ctx.createBuffer(1, Math.round(beat * 4 * ctx.sampleRate), ctx.sampleRate);
		var envelope = pump.buffer.getChannelData(0);
		for (var k = 0; k < envelope.length; k++) {
			var t = k * 4 / envelope.length;
			var elapsed = (t - (t >= 3 ? 3 : t >= 1.5 ? 1.5 : 0)) * beat;
			envelope[k] = 1 - states.showdown.fx.pump * Math.exp(-elapsed / 0.12);
		}
		pump.loop = true;
		pump.playbackRate.value = pump.buffer.duration / (beat * 4);
		var showdown = gain(drive(2.2), 0);
		pump.connect(showdown.gain);
		group.modulators.push(pump);
		send("showdown", showdown);

		var bright = gain(input, 1);
		gain(filter(input, "highpass", 2500), 0.12).connect(bright);
		send("win", echo(bright, states.win.fx, 2));
		var dark = gain(filter(input, "lowpass", states.broke.fx.low_pass_hz), 1);
		gain(filter(input, "lowpass", 140), 0.5).connect(dark);
		send("broke", dark);
	}
	function blendArrangement(group, weights, now) {
		var dry = 1;
		for (var state in group.fx) {
			if (state === "calm") continue;
			var weight = Number(weights["state_" + state] || 0);
			// Keep the dry crossfade independent of the filtered signal trim.
			group.fx[state].gain.setTargetAtTime(weight * group.trim[state], now, 0.018);
			dry -= weight;
		}
		group.fx.calm.gain.setTargetAtTime(Math.max(0, dry), now, 0.018);
		var drag = Number(weights.state_drunk || 0);
		group.leadDry.gain.setTargetAtTime(1 - drag, now, 0.035);
		group.leadLate.gain.setTargetAtTime(drag, now, 0.035);
	}
	function parsePayload(payload, fallback) {
		if (typeof payload === "string") {
			try {
				return JSON.parse(payload);
			} catch (_error) {
				return fallback || {};
			}
		}
		return payload || fallback || {};
	}
	function decodePcm16(payload, ctx) {
		var channels = Math.max(1, Math.min(2, Number(payload.channels || 1) | 0));
		var inputSampleRate = Math.max(1, Number(payload.sample_rate || 22050) | 0);
		var bytes = base64ToBytes(payload.data);
		var inputFrames = Math.max(1, Math.floor(bytes.length / (channels * 2)));
		// Chromium rejects AudioBuffer sample rates below 3000 Hz. The
		// bandwidth-bounded procedural music bed is intentionally rendered at
		// 1000 Hz, so upsample it here without changing its duration or pitch.
		var outputSampleRate = Math.max(3000, inputSampleRate);
		var outputFrames = Math.max(1, Math.round(inputFrames * outputSampleRate / inputSampleRate));
		var buffer = ctx.createBuffer(channels, outputFrames, outputSampleRate);
		if (outputSampleRate === inputSampleRate && bytes.length >= channels * 2) {
			var samples = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
			for (var channel = 0; channel < channels; channel += 1) {
				var output = buffer.getChannelData(channel);
				for (var frame = 0; frame < inputFrames; frame += 1) {
					output[frame] = samples.getInt16((frame * channels + channel) * 2, true) / 32768;
				}
			}
			return buffer;
		}
		for (var channel = 0; channel < channels; channel += 1) {
			var output = buffer.getChannelData(channel);
			for (var outputFrame = 0; outputFrame < outputFrames; outputFrame += 1) {
				var sourceFrame = Math.min(inputFrames - 1, Math.floor(outputFrame * inputSampleRate / outputSampleRate));
				var byteIndex = (sourceFrame * channels + channel) * 2;
				var lo = bytes[byteIndex] || 0;
				var hi = bytes[byteIndex + 1] || 0;
				var sampleValue = (hi << 8) | lo;
				if (sampleValue >= 32768) {
					sampleValue -= 65536;
				}
				output[outputFrame] = clamp(sampleValue / 32768, -1, 1);
			}
		}
		return buffer;
	}
	function decodeBthImaAdpcm(payload, ctx) {
		var bytes = payload.packed || base64ToBytes(payload.data);
		if (bytes.length < 19 || bytes[0] !== 66 || bytes[1] !== 84 || bytes[2] !== 72 || bytes[3] !== 65 || bytes[4] !== 1) {
			throw new Error("Invalid BTH IMA ADPCM stream");
		}
		var channels = Math.max(1, Math.min(2, bytes[5] | 0));
		var sampleRate = (bytes[8] | (bytes[9] << 8) | (bytes[10] << 16) | (bytes[11] << 24)) >>> 0;
		var frames = (bytes[12] | (bytes[13] << 8) | (bytes[14] << 16) | (bytes[15] << 24)) >>> 0;
		var dataOffset = 16 + channels * 3;
		if (!sampleRate || !frames || bytes.length <= dataOffset) {
			throw new Error("Truncated BTH IMA ADPCM stream");
		}
		var indexTable = [-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8];
		var stepTable = [7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767];
		var predictors = [];
		var indices = [];
		// Recreate the original held samples before the browser interpolates
		// the buffer to the device rate. Keep the encoded data compact.
		var stride = Number(payload.playback_stride || 1);
		// Index the mono state masters during the existing power scan.
		// A cue restores the decoder at its first sample, so there is no
		// full-song decode or second copy of a layer at a transition.
		var cue = payload.cue, cues = payload.cues;
		var width = frames / (payload.clips || 1);
		if (cues && (channels !== 1 || !Number.isInteger(width))) throw new Error("Invalid music bar bank");
		if (cue) frames = cue.width;
		var buffer = ctx.createBuffer(channels, frames * stride, sampleRate * stride);
		var outputs = [];
		for (var channel = 0; channel < channels; channel += 1) {
			var headerOffset = 16 + channel * 3;
			var predictor = (bytes[headerOffset + 1] << 8) | bytes[headerOffset];
			if (predictor >= 32768) predictor -= 65536;
			predictors[channel] = predictor;
			indices[channel] = Math.max(0, Math.min(88, bytes[headerOffset + 2] | 0));
			if (cue) {
				predictors[channel] = cue.sample;
				indices[channel] = cue.index;
			}
			outputs[channel] = buffer.getChannelData(channel);
			outputs[channel].fill(predictors[channel] / 32768, 0, stride);
		}
		var nibbleOffset = cue ? cue.frame : 0;
		if (cues) cues.push({frame: 0, width: width, sample: predictors[0], index: indices[0]});
		for (var frame = 1; frame < frames; frame += 1) {
			for (var channel = 0; channel < channels; channel += 1) {
				var packed = bytes[dataOffset + (nibbleOffset >> 1)] || 0;
				var code = (nibbleOffset & 1) ? (packed >> 4) & 15 : packed & 15;
				nibbleOffset += 1;
				var step = stepTable[indices[channel]];
				var delta = step >> 3;
				if (code & 4) delta += step;
				if (code & 2) delta += step >> 1;
				if (code & 1) delta += step >> 2;
				predictors[channel] += (code & 8) ? -delta : delta;
				predictors[channel] = clamp(predictors[channel], -32768, 32767);
				indices[channel] = clamp(indices[channel] + indexTable[code], 0, 88);
				if (cues && frame % width === 0) {
					cues.push({frame: frame, width: width, sample: predictors[0], index: indices[0]});
				}
				var sample = predictors[channel] / 32768;
				var offset = frame * stride;
				for (var repeat = 0; repeat < stride; repeat++) outputs[channel][offset + repeat] = sample;
			}
		}
		return buffer;
	}
	function stopEntry(entry) {
		if (!entry) {
			return;
		}
		entry.ended = true;
		var source = entry.source;
		var gain = entry.gain;
		if (source) {
			// Break the AudioBufferSourceNode -> onended -> entry -> source
			// cycle before releasing a stopped node. Chromium can otherwise keep
			// the source and its AudioBuffer alive well past a room transition.
			try {
				source.onended = null;
			} catch (_error) {
			}
		}
		stopNode(source);
		try {
			if (gain) {
				gain.disconnect();
			}
		} catch (_error) {
		}
		entry.source = null;
		entry.gain = null;
	}
	function releaseMusic(group) {
		if (!group) return;
		for (var role in group.sources) {
			stopEntry({source: group.sources[role], gain: group.gains[role]});
		}
		cancelNotes(group);
		if (group.fill) stopEntry(group.fill);
		if (group.fx) {
			for (var mod of group.modulators) stopNode(mod);
			for (var state in group.fx) group.fx[state].disconnect();
			group.input.disconnect();
			if (group.resampleShelf) group.resampleShelf.disconnect();
		}
		group.output.disconnect();
	}
	// Keep the old room audible during decoding. The audio clock owns the
	// overlap, including cleanup if the game thread stalls on arrival.
	function fadeRoom(bridge, previous, next) {
		releaseMusic(bridge.departingRoom);
		bridge.departingRoom = previous;
		var start = next.startedAt, end = start + 0.20;
		next.output.gain.setValueAtTime(0, start);
		next.output.gain.linearRampToValueAtTime(1, end);
		var level = previous.output.gain;
		var current = level.value;
		level.cancelScheduledValues(start);
		level.setValueAtTime(current, start);
		level.linearRampToValueAtTime(0, end);
		var sources = Object.values(previous.sources);
		sources[0].onended = function () {
			if (bridge.departingRoom !== previous) return;
			bridge.departingRoom = null;
			releaseMusic(previous);
		};
		for (var source of sources) source.stop(end);
	}
	window.BTHWebAudio = {
		version: BRIDGE_VERSION,
		ctx: null,
		master: null,
		output: null,
		highpass: null,
		compressor: null,
		sfxBus: null,
		musicBus: null,
		pcmBuffers: {},
		pcmMeta: {},
		pcmSerial: 0,
		pcmBudgetBytes: PCM_BUDGET_BYTES,
		sfxLoops: {},
		sfxOneShots: [],
		musicGroups: {},
		departingRoom: null,
		unlocked: false,
		pruneEndedOneShots: function () {
			var retained = [];
			for (var index = 0; index < this.sfxOneShots.length; index += 1) {
				var entry = this.sfxOneShots[index];
				if (!entry || entry.ended) {
					stopEntry(entry);
					continue;
				}
				retained.push(entry);
			}
			this.sfxOneShots = retained;
		},
		ensure: function () {
			var AudioCtor = window.AudioContext || window.webkitAudioContext;
			if (!AudioCtor) {
				return false;
			}
			if (this.ctx) {
				return true;
			}
			this.ctx = new AudioCtor();
			this.master = this.ctx.createGain();
			this.output = this.ctx.createGain();
			this.highpass = this.ctx.createBiquadFilter();
			this.compressor = this.ctx.createDynamicsCompressor();
			this.sfxBus = this.ctx.createGain();
			this.musicBus = this.ctx.createGain();
			this.master.gain.value = 0.72;
			this.output.gain.value = 0.92;
			this.sfxBus.gain.value = 1.0;
			this.musicBus.gain.value = 1.0;
			this.highpass.type = "highpass";
			this.highpass.frequency.value = 38;
			this.highpass.Q.value = 0.707;
			this.compressor.threshold.value = -6;
			this.compressor.knee.value = 12;
			this.compressor.ratio.value = 3;
			this.compressor.attack.value = 0.003;
			this.compressor.release.value = 0.18;
			this.sfxBus.connect(this.master);
			this.musicBus.connect(this.master);
			this.master.connect(this.highpass);
			this.highpass.connect(this.compressor);
			this.compressor.connect(this.output);
			this.output.connect(this.ctx.destination);
			return true;
		},
		unlock: function () {
			if (!this.ensure()) {
				return false;
			}
			this.unlocked = true;
			if (this.ctx.state !== "running") {
				this.ctx.resume();
			}
			return true;
		},
		activePcmKeys: function () {
			this.pruneEndedOneShots();
			var active = {};
			for (var loopId in this.sfxLoops) {
				if (Object.prototype.hasOwnProperty.call(this.sfxLoops, loopId) && this.sfxLoops[loopId] && !this.sfxLoops[loopId].ended) active[this.sfxLoops[loopId].key] = true;
			}
			for (var shotIndex = 0; shotIndex < this.sfxOneShots.length; shotIndex += 1) {
				var shot = this.sfxOneShots[shotIndex];
				if (shot && !shot.ended) active[shot.key] = true;
			}
			for (var groupId in this.musicGroups) {
				if (!Object.prototype.hasOwnProperty.call(this.musicGroups, groupId)) continue;
				var keys = this.musicGroups[groupId].keys || [];
				for (var keyIndex = 0; keyIndex < keys.length; keyIndex += 1) active[keys[keyIndex]] = true;
			}
			return active;
		},
		pcmStats: function () {
			var keys = Object.keys(this.pcmBuffers);
			var bytes = 0;
			for (var index = 0; index < keys.length; index += 1) bytes += Number((this.pcmMeta[keys[index]] || {}).bytes || 0);
			return JSON.stringify({ count: keys.length, bytes: bytes, budget_bytes: this.pcmBudgetBytes, keys: keys });
		},
		touchPcm: function (key) {
			if (!this.pcmMeta[key]) return;
			this.pcmSerial += 1;
			this.pcmMeta[key].lastUsed = this.pcmSerial;
		},
		disposePcm: function (payload) {
			payload = parsePayload(payload, {});
			var requested = Array.isArray(payload) ? payload : (Array.isArray(payload.keys) ? payload.keys : []);
			var active = this.activePcmKeys();
			var removed = [];
			for (var index = 0; index < requested.length; index += 1) {
				var key = String(requested[index] || "");
				if (!key || active[key] || !this.pcmBuffers[key]) continue;
				delete this.pcmBuffers[key];
				delete this.pcmMeta[key];
				removed.push(key);
			}
			return JSON.stringify({ removed_keys: removed, stats: JSON.parse(this.pcmStats()) });
		},
		clearInactivePcm: function () {
			var active = this.activePcmKeys();
			var inactive = Object.keys(this.pcmBuffers).filter(function (key) { return !active[key]; });
			return this.disposePcm({ keys: inactive });
		},
		setPcmBudget: function (payload) {
			payload = parsePayload(payload, {});
			this.pcmBudgetBytes = Math.max(0, Math.floor(Number(payload.budget_bytes || 0)));
			return this.evictPcm(Array.isArray(payload.protected_keys) ? payload.protected_keys : []);
		},
		evictPcm: function (protectedKeys) {
			var protectedSet = this.activePcmKeys();
			protectedKeys = Array.isArray(protectedKeys) ? protectedKeys : [];
			for (var protectIndex = 0; protectIndex < protectedKeys.length; protectIndex += 1) protectedSet[String(protectedKeys[protectIndex] || "")] = true;
			var stats = JSON.parse(this.pcmStats());
			while (stats.bytes > this.pcmBudgetBytes) {
				var victim = "";
				var oldest = Number.MAX_SAFE_INTEGER;
				var keys = Object.keys(this.pcmBuffers);
				for (var index = 0; index < keys.length; index += 1) {
					var key = keys[index];
					var age = Number((this.pcmMeta[key] || {}).lastUsed || 0);
					if (!protectedSet[key] && age < oldest) { victim = key; oldest = age; }
				}
				if (!victim) break;
				delete this.pcmBuffers[victim];
				delete this.pcmMeta[victim];
				stats = JSON.parse(this.pcmStats());
			}
			return this.pcmStats();
		},
		registerPcm: function (payload, protectedKeys) {
			payload = parsePayload(payload, {});
			if (!this.ensure()) {
				return false;
			}
			var key = String(payload.key || "");
			if (!key) {
				return false;
			}
			if (this.pcmBuffers[key]) {
				this.touchPcm(key);
				return true;
			}
			if (!payload.data) {
				return false;
			}
			try {
				var packed = payload.state_layer ? base64ToBytes(payload.data) : null;
				var cues = packed ? [] : null;
				var encoded = packed ? {packed: packed, cues: cues, clips: payload.clips} : payload;
				var decoded = payload.codec === "bth_ima_adpcm4" ? decodeBthImaAdpcm(encoded, this.ctx) : decodePcm16(payload, this.ctx);
				this.pcmBuffers[key] = packed || decoded;
				this.pcmMeta[key] = {
					bytes: packed ? packed.length : decoded.length * decoded.numberOfChannels * 4,
					lastUsed: ++this.pcmSerial,
					cues: cues,
					duration: decoded.duration,
					power: packed ? bufferPower(decoded) : undefined
				};
				var pending = Array.isArray(protectedKeys) ? protectedKeys.slice() : [];
				pending.push(key);
				this.evictPcm(pending);
			} catch (error) {
				console.error("BTH Web Audio PCM decode failed:", error);
				return false;
			}
			return true;
		},
		playPcm: function (payload) {
			payload = parsePayload(payload, {});
			// Browser policy only permits resume() from an actual user gesture.
			// FoundationMain provides that explicit unlock boundary. Do not retry
			// resume for every simulation-authored one-shot while the context is
			// suspended: Chromium logs and schedules each rejected attempt on the
			// main thread. A cabinet loop may be queued silently before unlock so it
			// begins at the correct phase when the user's first gesture resumes audio.
			if (!this.ensure() || (!this.unlocked && !payload.loop) || !this.registerPcm(payload, [String(payload.key || "")])) {
				return false;
			}
			var ctx = this.ctx;
			var key = String(payload.key || "");
			var buffer = this.pcmBuffers[key];
			if (!buffer) {
				return false;
			}
			var source = ctx.createBufferSource();
			var gain = ctx.createGain();
			var isLoop = !!payload.loop;
			var loopId = String(payload.loop_id || "");
			var profileId = String(payload.profile_id || "");
			var maxVoices = Math.max(1, Math.min(10, Number(payload.max_voices || 10) | 0));
			var globalMaxVoices = 10;
			this.pruneEndedOneShots();
			if (!isLoop && profileId) {
				var sameProfile = this.sfxOneShots.filter(function (candidate) {
					return candidate.profileId === profileId;
				});
				if (sameProfile.length >= maxVoices) {
					var stolen = sameProfile[0];
					stolen.ended = true;
					stopEntry(stolen);
					this.sfxOneShots = this.sfxOneShots.filter(function (candidate) {
						return candidate !== stolen;
					});
				}
			}
			// Match the native ten-player pool. Once the requesting surface is
			// within its own cap, steal the oldest remaining global one-shot.
			if (!isLoop && this.sfxOneShots.length >= globalMaxVoices) {
				var oldestGlobal = this.sfxOneShots[0];
				oldestGlobal.ended = true;
				stopEntry(oldestGlobal);
				this.sfxOneShots = this.sfxOneShots.filter(function (candidate) {
					return candidate !== oldestGlobal;
				});
			}
			source.buffer = buffer;
			source.loop = isLoop;
			source.playbackRate.value = clamp(Number(payload.pitch || 1), 0.35, 2.5);
			if (isLoop) {
				var loopStart = Math.max(0, Number(payload.loop_begin_frame || 0)) / Math.max(1, Number(payload.sample_rate || buffer.sampleRate));
				var loopEnd = Math.max(loopStart + 0.001, Number(payload.loop_end_frame || 0) / Math.max(1, Number(payload.sample_rate || buffer.sampleRate)));
				source.loopStart = clamp(loopStart, 0, buffer.duration);
				source.loopEnd = clamp(loopEnd, source.loopStart + 0.001, buffer.duration);
			}
			gain.gain.value = clamp(dbToGain(payload.volume_db), 0, 1.25);
			source.connect(gain);
			gain.connect(this.sfxBus);
			if (loopId) {
				this.stopLoop(loopId);
			}
			var entry = { source: source, gain: gain, key: key, profileId: profileId, ended: false, paused: false, pitch: source.playbackRate.value, outputGain: gain.gain.value };
			source.onended = function () {
				entry.ended = true;
				try {
					source.disconnect();
				} catch (_error) {
				}
				try {
					gain.disconnect();
				} catch (_error) {
				}
				if (loopId && window.BTHWebAudio && window.BTHWebAudio.sfxLoops[loopId] === entry) {
					delete window.BTHWebAudio.sfxLoops[loopId];
				}
				source.onended = null;
				entry.source = null;
				entry.gain = null;
			};
			if (loopId) {
				this.sfxLoops[loopId] = entry;
			} else {
				this.sfxOneShots.push(entry);
			}
			source.start(0);
			return true;
		},
		stopLoop: function (loopId) {
			loopId = String(loopId || "");
			if (!loopId || !this.sfxLoops[loopId]) {
				return true;
			}
			stopEntry(this.sfxLoops[loopId]);
			delete this.sfxLoops[loopId];
			return true;
		},
		setLoopPaused: function (loopId, paused) {
			loopId = String(loopId || "");
			var entry = this.sfxLoops[loopId];
			if (!entry || !entry.source || !entry.gain || entry.ended) {
				return false;
			}
			paused = !!paused;
			if (entry.paused === paused) {
				return true;
			}
			entry.paused = paused;
			var now = this.ctx.currentTime;
			entry.source.playbackRate.cancelScheduledValues(now);
			entry.gain.gain.cancelScheduledValues(now);
			entry.source.playbackRate.setValueAtTime(paused ? 0 : Number(entry.pitch || 1), now);
			entry.gain.gain.setValueAtTime(paused ? 0 : Number(entry.outputGain || 0), now);
			return true;
		},
		playMusicStems: function (payload) {
			payload = parsePayload(payload, {});
			// Music sources are intentionally allowed to queue on a suspended graph;
			// only the explicit user-gesture path may request context resume.
			if (!this.ensure()) {
				return false;
			}
			var groupId = String(payload.group_id || "music");
			var stems = Array.isArray(payload.stems) ? payload.stems : [];
			if (!stems.length) {
				return false;
			}
			var previous = this.musicGroups[groupId];
			var pendingKeys = stems.map(function (stem) { return String((stem || {}).key || ""); });
			for (var part of stems) {
				if (!part || !part.role || !this.registerPcm(part, pendingKeys)) {
					this.evictPcm([]);
					return false;
				}
			}
			var ctx = this.ctx;
			var group = {
				key: String(payload.stem_set_key || ""),
				sources: {},
				output: ctx.createGain(),
				gains: {},
				startedAt: ctx.currentTime,
				position: Math.max(0, Number(payload.position || 0)),
				keys: []
			};
			group.output.connect(this.musicBus);
			group.layers = {};
			group.layerKeys = {};
			group.notes = new Map();
			group.bars = Number(payload.bars || 1);
			group.power = {};
			var hasLayers = stems.some(function (stem) { return stem && stem.state_layer; });
			if (hasLayers) group.input = ctx.createGain();
			for (var stem of stems) {
				var role = stem.role;
				var buffer = this.pcmBuffers[stem.key];
				if (role === "fill") {
					group.fillBuffer = buffer;
					group.keys.push(stem.key);
					continue;
				}
				var gain = ctx.createGain();
				gain.connect(group.input || group.output);
				if (stem.state_layer) {
					group.layerKeys[role] = stem.key;
					group.layers[role] = gain;
					gain.gain.value = 0;
				} else {
					var source = ctx.createBufferSource();
					source.buffer = buffer;
					source.loop = true;
					source.loopEnd = buffer.duration;
					source.connect(gain);
					group.duration = buffer.duration;
					gain.gain.value = clamp(dbToGain(stem.volume_db), 0, 1.25);
					group.sources[role] = source;
				}
				if (hasLayers) {
					var meta = this.pcmMeta[stem.key];
					if (meta.power === undefined) meta.power = bufferPower(buffer);
					var parent = role.endsWith("_percussion") ? role.slice(0, -11) : role;
					var factor = stem.state_layer ? meta.duration * group.bars / (meta.cues.length * group.duration) : 1;
					group.power[parent] = (group.power[parent] || 0) + meta.power * factor;
				}
				group.gains[role] = gain;
				group.keys.push(String(stem.key || ""));
			}
			if (!Object.keys(group.sources).length) {
				releaseMusic(group);
				return false;
			}
			if (hasLayers) connectArrangement(ctx, group, group.output, payload.states, payload.neutral, payload.room_drive);
			// Decode first, then start the whole group at one AudioContext timestamp.
			group.startedAt = ctx.currentTime;
			if (previous && groupId === "music" && ctx.state === "running") {
				fadeRoom(this, previous, group);
			} else {
				releaseMusic(previous);
			}
			for (var name in group.sources) {
				var node = group.sources[name];
				node.start(group.startedAt, group.position % node.loopEnd);
			}
			if (hasLayers) {
				for (var mod of group.modulators) {
					if (mod.buffer) mod.start(group.startedAt, group.position * mod.playbackRate.value % mod.buffer.duration);
					else mod.start(group.startedAt);
				}
			}
			this.musicGroups[groupId] = group;
			// Retired sources own their buffers until the fade ends. Allow
			// the cache to drop those keys as soon as the new room takes over.
			if (previous) this.evictPcm([]);
			return true;
		},
		playMusicBar: function (bar, state) {
			var group = this.musicGroups.music;
			if (!group || !group.input) return;
			cancelNotes(group, bar);
			if (state === "calm") return;
			var time = group.startedAt - group.position + bar * group.duration / group.bars;
			time += Math.round((this.ctx.currentTime - time) / group.duration) * group.duration;
			var role = "state_" + state;
			cueLayer(this, group, role, bar, time);
			cueLayer(this, group, role + "_percussion", bar, time);
			if (state === "heatmax") cueLayer(this, group, "state_siren", bar, time);
		},
		playMusicFill: function (level) {
			var group = this.musicGroups.music;
			if (!group || !group.fillBuffer || !group.input || group.fill || !this.unlocked) return;
			var source = this.ctx.createBufferSource();
			var gain = this.ctx.createGain();
			source.buffer = group.fillBuffer;
			gain.gain.value = clamp(level, 0, 1);
			source.connect(gain);
			gain.connect(group.input);
			group.fill = { source: source, gain: gain };
			source.onended = function () {
				gain.disconnect();
				source.disconnect();
				group.fill = null;
			};
			source.start();
		},
		musicSourcePower: function () {
			var group = this.musicGroups.music;
			return JSON.stringify(group ? group.power : {});
		},
		musicPosition: function () {
			var group = this.musicGroups.music;
			if (!group || !group.duration) return -1;
			return (group.position + this.ctx.currentTime - group.startedAt) % group.duration;
		},
		setMusicMix: function (payload) {
			payload = parsePayload(payload, {});
			if (!this.ensure()) {
				return false;
			}
			var groupId = String(payload.group_id || "music");
			var group = this.musicGroups[groupId];
			if (!group) {
				return false;
			}
			var volumes = payload.volumes_db || {};
			var now = this.ctx.currentTime;
			for (var layer in group.layers) {
				var db = Number((payload.layer_db || {})[layer]);
				var level = Number.isFinite(db) && db > -80 ? dbToGain(db) : 0;
				group.layers[layer].gain.setTargetAtTime(level, now, 0.025);
			}
			if (group.fx) {
				var taps = payload.room_send || {};
				var scale = Number(payload.room_scale || 1);
				for (var role in group.roomTaps) {
					group.roomTaps[role].gain.setTargetAtTime(Number(taps[role] || 0), now, 0.018);
				}
				group.roomIn.gain.setTargetAtTime(1 / scale, now, 0.018);
				group.roomOut.gain.setTargetAtTime(scale * group.roomPost, now, 0.018);
				blendArrangement(group, payload.weights || {}, now);
			}
			for (var role in volumes) {
				if (!Object.prototype.hasOwnProperty.call(volumes, role) || !group.gains[role]) {
					continue;
				}
				var level = volumes[role] <= -80 ? 0 : clamp(dbToGain(volumes[role]), 0, 1.25);
				group.gains[role].gain.setTargetAtTime(level, now, group.fx ? 0.018 : 0.08);
			}
			return true;
		},
		setBusLevels: function (payload) {
			payload = parsePayload(payload, {});
			if (!this.ensure()) {
				return false;
			}
			var ctx = this.ctx;
			var now = ctx.currentTime;
			this.master.gain.setTargetAtTime(clamp(Number(payload.master || 0), 0, 1), now, 0.025);
			this.musicBus.gain.setTargetAtTime(clamp(Number(payload.music || 0), 0, 1), now, 0.025);
			this.sfxBus.gain.setTargetAtTime(clamp(Number(payload.sfx || 0), 0, 1), now, 0.025);
			return true;
		},
		stopMusic: function (payload) {
			payload = parsePayload(payload, {});
			var groupId = "";
			if (typeof payload === "string") {
				groupId = payload;
			} else {
				groupId = String(payload.group_id || "");
			}
			if (groupId) {
				if (groupId === "music") {
					releaseMusic(this.departingRoom);
					this.departingRoom = null;
				}
				releaseMusic(this.musicGroups[groupId]);
				delete this.musicGroups[groupId];
				return true;
			}
			for (var id in this.musicGroups) {
				if (Object.prototype.hasOwnProperty.call(this.musicGroups, id)) {
					this.stopMusic({ group_id: id });
				}
			}
			return true;
		},
		stopAll: function () {
			this.stopMusic();
			for (var loopId in this.sfxLoops) {
				if (Object.prototype.hasOwnProperty.call(this.sfxLoops, loopId)) {
					this.stopLoop(loopId);
				}
			}
			for (var index = 0; index < this.sfxOneShots.length; index += 1) {
				this.sfxOneShots[index].ended = true;
				stopEntry(this.sfxOneShots[index]);
			}
			this.sfxOneShots = [];
			return true;
		}
	};
	return true;
})()
"""


static func available() -> bool:
	return WEB_AUDIO_BRIDGE_ENABLED and OS.has_feature("web")


static func ensure() -> void:
	if not available():
		return
	if _ensured and _bridge_interface != null:
		return
	if not _ensured:
		_record_bridge_call("install_eval", WEB_AUDIO_SCRIPT.length())
		JavaScriptBridge.eval(WEB_AUDIO_SCRIPT, true)
		_ensured = true
	_bridge_interface = JavaScriptBridge.get_interface("BTHWebAudio")
	if _bridge_interface != null:
		var budget_payload := JSON.stringify({"budget_bytes": _bridge_pcm_budget_bytes, "protected_keys": []})
		_record_bridge_call("set_pcm_budget", budget_payload.length())
		_bridge_interface.setPcmBudget(budget_payload)


static func _bridge_ready() -> bool:
	if not available():
		return false
	ensure()
	return _bridge_interface != null


static func unlock() -> void:
	if not available():
		return
	ensure()
	if _bridge_interface == null:
		return
	_record_bridge_call("unlock", 0)
	_bridge_interface.unlock()
	_sync_output_levels()


static func play_stream(stream: AudioStream, stream_id: String, volume_db: float = 0.0, pitch: float = 1.0, loop_id: String = "", force_loop: bool = false, profile_id: String = "", max_voices: int = 10) -> bool:
	if not available():
		return false
	if not _bridge_ready():
		return false
	_sync_output_levels()
	var payload := _stream_payload(stream, stream_id, volume_db, pitch, loop_id, force_loop)
	if payload.is_empty():
		return false
	payload["profile_id"] = profile_id.strip_edges()
	payload["max_voices"] = clampi(max_voices, 1, 10)
	var payload_json := JSON.stringify(payload)
	_record_bridge_call("play_pcm", payload_json.length())
	if not bool(_bridge_interface.playPcm(payload_json)):
		return false
	_mark_pcm_registered(payload)
	return true
static func stop_loop(loop_id: String) -> void:
	if not available():
		return
	var safe_loop_id := loop_id.strip_edges()
	if safe_loop_id.is_empty():
		return
	if not _bridge_ready():
		return
	_record_bridge_call("stop_loop", safe_loop_id.length())
	_bridge_interface.stopLoop(safe_loop_id)


static func set_loop_paused(loop_id: String, paused: bool) -> bool:
	if not available() or not _bridge_ready():
		return false
	var safe_loop_id := loop_id.strip_edges()
	if safe_loop_id.is_empty():
		return false
	_record_bridge_call("pause_loop" if paused else "resume_loop", safe_loop_id.length())
	return bool(_bridge_interface.setLoopPaused(safe_loop_id, paused))


static func play_music_stems(group_id: String, stem_set_key: String, stem_set: Dictionary, role_volume_db: Dictionary, resume_position: float) -> bool:
	if not available():
		return false
	if not _bridge_ready():
		return false
	_sync_output_levels()
	var stems_value: Variant = stem_set.get("stems", {})
	if typeof(stems_value) != TYPE_DICTIONARY:
		return false
	var stems: Dictionary = stems_value
	var safe_group_id := group_id.strip_edges()
	if safe_group_id.is_empty():
		safe_group_id = "music"
	var safe_stem_key := stem_set_key.strip_edges()
	if safe_stem_key.is_empty():
		safe_stem_key = str(stem_set.get("palette_id", stem_set.get("track_id", "music")))
	var payload_identity := "%s|%s" % [safe_group_id, safe_stem_key]
	if _last_music_payload_key == payload_identity and bool(_active_music_groups.get(safe_group_id, false)):
		return true
	var stem_payloads: Array = []
	var layers: Dictionary = stem_set.get("state_layers", {})
	var strides: Dictionary = stem_set.get("playback_strides", {})
	for role_value in WEB_MUSIC_STEM_ROLES + layers.keys():
		var role := str(role_value)
		var stream_value: Variant = layers.get(role, stems.get(role))
		if not (stream_value is AudioStream):
			continue
		var stream := stream_value as AudioStream
		if stream is AudioStreamWAV and not wav_has_signal(stream as AudioStreamWAV):
			continue
		var payload := _stream_payload(stream, "%s:%s:%s" % [safe_group_id, safe_stem_key, role], float(role_volume_db.get(role, -80.0)), 1.0, "", role != "fill")
		if payload.is_empty():
			continue
		payload["role"] = role
		if strides.has(role):
			payload["playback_stride"] = strides[role]
		if layers.has(role) and role != "fill":
			payload["state_layer"] = true
			payload["clips"] = 1 if role == "state_siren" or role.ends_with("_percussion") else int(stem_set.bars)
		stem_payloads.append(payload)
	if stem_payloads.is_empty():
		return false
	var payload := {
		"group_id": safe_group_id,
		"stem_set_key": safe_stem_key,
		"bars": int(stem_set.get("bars", 1)),
		"states": stem_set.get("state_config", {}),
		"room_drive": float(stem_set.get("room_drive", 0.0)),
		"neutral": stem_set.get("neutral_mix", {}),
		"position": maxf(0.0, resume_position),
		"stems": stem_payloads,
	}
	var payload_json := JSON.stringify(payload)
	_record_bridge_call("play_music_stems", payload_json.length())
	if not bool(_bridge_interface.playMusicStems(payload_json)):
		return false
	for stem_payload_value in stem_payloads:
		if typeof(stem_payload_value) == TYPE_DICTIONARY:
			_mark_pcm_registered(stem_payload_value as Dictionary)
	if not layers.is_empty():
		for part in stems.values() + layers.values():
			if part is AudioStreamWAV and part.has_meta(PCM_BASE64_META):
				part.remove_meta(PCM_BASE64_META)
	_last_music_payload_key = payload_identity
	_active_music_groups[safe_group_id] = true
	_last_music_mix_keys.erase(safe_group_id)
	_last_music_mix_msec.erase(safe_group_id)
	return true


static func play_music_bar(bar: int, state: String) -> void:
	if _bridge_ready():
		_bridge_interface.playMusicBar(bar, state)


static func play_music_fill(level: float) -> void:
	if _bridge_ready():
		_bridge_interface.playMusicFill(level)


static func music_source_power() -> Dictionary:
	if not _bridge_ready():
		return {}
	var result: Variant = JSON.parse_string(str(_bridge_interface.musicSourcePower()))
	return result if result is Dictionary else {}


static func music_position() -> float:
	return float(_bridge_interface.musicPosition()) if _bridge_ready() else -1.0


static func set_music_mix(group_id: String, role_volume_db: Dictionary, layer_db: Dictionary = {}, weights: Dictionary = {},
		room_send: Dictionary = {}, room_scale: float = 1.0) -> void:
	if not available():
		return
	if not _bridge_ready():
		return
	_sync_output_levels()
	var safe_group_id := group_id.strip_edges()
	if safe_group_id.is_empty():
		safe_group_id = "music"
	var volumes_db := {}
	for role_value in WEB_MUSIC_STEM_ROLES:
		var role := str(role_value)
		volumes_db[role] = snappedf(float(role_volume_db.get(role, -80.0)), 0.01)
	var payload_key := JSON.stringify([volumes_db, layer_db, weights, room_send, room_scale])
	if str(_last_music_mix_keys.get(safe_group_id, "")) == payload_key:
		return
	var now_msec := Time.get_ticks_msec()
	var last_msec := int(_last_music_mix_msec.get(safe_group_id, 0))
	# The 250 ms arrangement glide needs more than one intermediate update.
	var interval := 16 if not layer_db.is_empty() else WEB_MUSIC_MIX_MIN_INTERVAL_MSEC
	if last_msec > 0 and now_msec - last_msec < interval:
		return
	_last_music_mix_keys[safe_group_id] = payload_key
	_last_music_mix_msec[safe_group_id] = now_msec
	var payload := {
		"group_id": safe_group_id,
		"volumes_db": volumes_db,
		"layer_db": layer_db,
		"weights": weights,
		"room_send": room_send,
		"room_scale": room_scale,
	}
	var payload_json := JSON.stringify(payload)
	_record_bridge_call("set_music_mix", payload_json.length())
	_bridge_interface.setMusicMix(payload_json)


static func stop_music(group_id: String = "") -> void:
	if not available():
		return
	if not _bridge_ready():
		return
	_last_music_payload_key = ""
	var safe_group_id := group_id.strip_edges()
	if safe_group_id.is_empty():
		if _active_music_groups.is_empty():
			return
		_last_music_mix_keys.clear()
		_last_music_mix_msec.clear()
		_active_music_groups.clear()
	else:
		if not bool(_active_music_groups.get(safe_group_id, false)):
			return
		_last_music_mix_keys.erase(safe_group_id)
		_last_music_mix_msec.erase(safe_group_id)
		_active_music_groups.erase(safe_group_id)
	var payload := {"group_id": safe_group_id}
	var payload_json := JSON.stringify(payload)
	_record_bridge_call("stop_music", payload_json.length())
	_bridge_interface.stopMusic(payload_json)
static func clear_inactive_pcm() -> Dictionary:
	if not available() or not _bridge_ready():
		return _tracked_pcm_stats()
	_record_bridge_call("clear_inactive_pcm", 0)
	var result := _parse_bridge_pcm_result(_bridge_interface.clearInactivePcm())
	_sync_registered_pcm_from_result(result)
	return result


# Coordinates the bridge's decoded AudioBuffer LRU with the raw/base64 owner.
# The caller reports its retained bytes and the browser receives only the
# remaining portion of the one process-wide PCM ceiling.
static func set_shared_pcm_budget(total_budget_bytes: int, owner_retained_bytes: int) -> Dictionary:
	_shared_pcm_budget_bytes = maxi(1, total_budget_bytes)
	_shared_pcm_owner_bytes = clampi(owner_retained_bytes, 0, _shared_pcm_budget_bytes)
	_bridge_pcm_budget_bytes = maxi(0, _shared_pcm_budget_bytes - _shared_pcm_owner_bytes)
	if available() and _bridge_ready():
		var payload := JSON.stringify({
			"budget_bytes": _bridge_pcm_budget_bytes,
			# The JavaScript LRU derives protection from live loops, one-shots, and
			# music groups. Supplying stale GDScript registrations here would make
			# inactive decoded buffers unevictable.
			"protected_keys": [],
		})
		_record_bridge_call("set_pcm_budget", payload.length())
		var result := _parse_bridge_pcm_result(_bridge_interface.setPcmBudget(payload))
		_sync_registered_pcm_from_result(result)
	return shared_pcm_policy_snapshot()


static func shared_pcm_policy_snapshot() -> Dictionary:
	var bridge := _actual_pcm_stats()
	var bridge_bytes := int(bridge.get("bytes", 0))
	var combined_bytes := _shared_pcm_owner_bytes + bridge_bytes
	return {
		"shared_pcm_owner_bytes": _shared_pcm_owner_bytes,
		"web_decoded_bytes": bridge_bytes,
		"combined_pcm_bytes": combined_bytes,
		"combined_pcm_budget_bytes": _shared_pcm_budget_bytes,
		"combined_pcm_within_budget": combined_bytes <= _shared_pcm_budget_bytes,
		"web_decoded_budget_bytes": int(bridge.get("budget_bytes", _bridge_pcm_budget_bytes)),
		"web_decoded_actual": bool(bridge.get("actual", false)),
	}
static func reset_debug_stats() -> void:
	_call_counts = {}
	_payload_bytes = 0
	_preencoded_payload_hits = 0
	_synchronous_payload_encodes = 0


static func _sync_output_levels() -> void:
	if _bridge_interface == null:
		return
	var levels := {
		"master": _audio_bus_linear("Master"),
		"music": _audio_bus_linear("Music"),
		"sfx": _audio_bus_linear("SFX"),
	}
	var levels_key := JSON.stringify(levels)
	if levels_key == _last_bus_levels_key:
		return
	_last_bus_levels_key = levels_key
	_record_bridge_call("set_bus_levels", levels_key.length())
	_bridge_interface.setBusLevels(levels_key)


static func _audio_bus_linear(bus_name: String) -> float:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return 1.0
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(bus_index)), 0.0, 1.0)


static func debug_stats() -> Dictionary:
	var pcm := _actual_pcm_stats()
	var shared := shared_pcm_policy_snapshot()
	return {
		"available": available(),
		"ensured": _ensured,
		"call_counts": _call_counts.duplicate(true),
		"payload_bytes": _payload_bytes,
		"preencoded_payload_hits": _preencoded_payload_hits,
		"synchronous_payload_encodes": _synchronous_payload_encodes,
		"registered_pcm_count": int(pcm.get("count", _registered_pcm_keys.size())),
		"registered_pcm_bytes": int(pcm.get("bytes", 0)),
		"registered_pcm_keys": (pcm.get("keys", []) as Array).duplicate(),
		"pcm_budget_bytes": int(pcm.get("budget_bytes", _bridge_pcm_budget_bytes)),
		"pcm_diagnostics_actual": bool(pcm.get("actual", false)),
		"shared_pcm_owner_bytes": int(shared.get("shared_pcm_owner_bytes", 0)),
		"combined_pcm_bytes": int(shared.get("combined_pcm_bytes", 0)),
		"combined_pcm_budget_bytes": int(shared.get("combined_pcm_budget_bytes", _shared_pcm_budget_bytes)),
		"combined_pcm_within_budget": bool(shared.get("combined_pcm_within_budget", false)),
		"active_music_group_count": _active_music_groups.size(),
	}


static func mix_contract_snapshot() -> Dictionary:
	return {
		"version": WEB_AUDIO_VERSION,
		"master_gain": WEB_MASTER_GAIN,
		"output_gain": WEB_OUTPUT_GAIN,
		"highpass_hz": WEB_HIGHPASS_HZ,
		"compressor_threshold_db": WEB_COMPRESSOR_THRESHOLD_DB,
		"compressor_ratio": WEB_COMPRESSOR_RATIO,
		"sfx_max_gain": WEB_SFX_MAX_GAIN,
		"minimum_buffer_sample_rate": WEB_AUDIO_MIN_BUFFER_SAMPLE_RATE,
		"music_mix_min_interval_msec": WEB_MUSIC_MIX_MIN_INTERVAL_MSEC,
		"stream_bridge_enabled": WEB_AUDIO_BRIDGE_ENABLED,
		"pcm_stream_bridge_default": WEB_AUDIO_BRIDGE_ENABLED,
		"native_godot_audio_default": false,
		"script_has_version_guard": WEB_AUDIO_SCRIPT.find("version === BRIDGE_VERSION") >= 0,
		"script_has_highpass": WEB_AUDIO_SCRIPT.find("this.highpass.type = \"highpass\"") >= 0 and WEB_AUDIO_SCRIPT.find("this.highpass.frequency.value = 38") >= 0,
		"script_has_compressor": WEB_AUDIO_SCRIPT.find("createDynamicsCompressor") >= 0 and WEB_AUDIO_SCRIPT.find("this.compressor.threshold.value = -6") >= 0,
		"script_has_pcm_decoder": WEB_AUDIO_SCRIPT.find("decodePcm16") >= 0 and WEB_AUDIO_SCRIPT.find("createBuffer(channels, outputFrames, outputSampleRate)") >= 0,
		"script_has_adpcm_decoder": WEB_AUDIO_SCRIPT.find("decodeBthImaAdpcm") >= 0 and WEB_AUDIO_SCRIPT.find("bth_ima_adpcm4") >= 0,
		"script_resamples_low_rate_pcm": WEB_AUDIO_SCRIPT.find("Math.max(3000, inputSampleRate)") >= 0 and WEB_AUDIO_SCRIPT.find("outputFrame * inputSampleRate / outputSampleRate") >= 0,
		"script_rejects_empty_music_groups": WEB_AUDIO_SCRIPT.find("if (!Object.keys(group.sources).length)") >= 0,
		"script_accepts_json_payloads": WEB_AUDIO_SCRIPT.find("parsePayload") >= 0 and WEB_AUDIO_SCRIPT.find("JSON.parse(payload)") >= 0,
		"script_has_music_stems": WEB_AUDIO_SCRIPT.find("playMusicStems") >= 0 and WEB_AUDIO_SCRIPT.find("setMusicMix") >= 0,
		"script_syncs_user_bus_levels": WEB_AUDIO_SCRIPT.find("setBusLevels") >= 0 and WEB_AUDIO_SCRIPT.find("this.musicBus.gain.setTargetAtTime") >= 0 and WEB_AUDIO_SCRIPT.find("this.sfxBus.gain.setTargetAtTime") >= 0,
		"script_has_loop_stop": WEB_AUDIO_SCRIPT.find("stopLoop") >= 0,
		"script_has_loop_pause_resume": WEB_AUDIO_SCRIPT.find("setLoopPaused") >= 0 and WEB_AUDIO_SCRIPT.find("playbackRate.setValueAtTime(paused ? 0") >= 0,
		"script_has_pcm_byte_lru": WEB_AUDIO_SCRIPT.find("pcmBudgetBytes") >= 0 and WEB_AUDIO_SCRIPT.find("evictPcm") >= 0 and WEB_AUDIO_SCRIPT.find("lastUsed") >= 0,
		"script_has_pcm_disposal": WEB_AUDIO_SCRIPT.find("disposePcm") >= 0 and WEB_AUDIO_SCRIPT.find("clearInactivePcm") >= 0,
		"script_releases_stopped_nodes": WEB_AUDIO_SCRIPT.find("source.onended = null") >= 0 \
			and WEB_AUDIO_SCRIPT.find("entry.source = null") >= 0 \
			and WEB_AUDIO_SCRIPT.find("pruneEndedOneShots") >= 0,
		"diagnostics_report_actual_pcm": WEB_AUDIO_SCRIPT.find("pcmStats") >= 0 and WEB_AUDIO_SCRIPT.find("decoded.length * decoded.numberOfChannels * 4") >= 0,
		"pcm_budget_bytes": WEB_PCM_CACHE_BUDGET_BYTES,
		"script_has_global_sfx_cap": WEB_AUDIO_SCRIPT.find("var globalMaxVoices = 10") >= 0 \
			and WEB_AUDIO_SCRIPT.find("this.sfxOneShots.length >= globalMaxVoices") >= 0,
		"script_requires_explicit_one_shot_unlock": WEB_AUDIO_SCRIPT.find("(!this.unlocked && !payload.loop)") >= 0 \
			and WEB_AUDIO_SCRIPT.find("if (!this.ensure() || (!this.unlocked && !payload.loop)") >= 0,
		"script_has_oscillator_fallback": WEB_AUDIO_SCRIPT.find("createOscillator") >= 0,
		"bridge_uses_direct_interface": true,
		"telemetry_uses_call_payload_names": true,
		"bridge_skips_silent_music_stems": true,
		"bridge_skips_duplicate_music_stems": true,
		"bridge_skips_duplicate_music_stops": true,
		"script_limits_sfx_gain": WEB_AUDIO_SCRIPT.find("clamp(dbToGain(payload.volume_db), 0, 1.25)") >= 0,
	}


static func _stream_payload(stream: AudioStream, stream_id: String, volume_db: float, pitch: float, loop_id: String, force_loop: bool) -> Dictionary:
	if not (stream is AudioStreamWAV):
		return {}
	var wav := stream as AudioStreamWAV
	var is_pcm16 := wav.format == AudioStreamWAV.FORMAT_16_BITS
	var is_web_adpcm := wav.format == AudioStreamWAV.FORMAT_IMA_ADPCM
	if not is_pcm16 and not is_web_adpcm:
		return {}
	var data := wav.data
	var channels := 2 if wav.stereo else 1
	var bytes_per_frame := maxi(1, channels * 2)
	var frames := maxi(1, int(data.size() / bytes_per_frame)) if is_pcm16 else maxi(1, int(wav.loop_end))
	if data.is_empty():
		return {}
	var sample_rate := maxi(1, wav.mix_rate)
	var loop_begin := clampi(int(wav.loop_begin), 0, maxi(0, frames - 1))
	var loop_end := int(wav.loop_end)
	if loop_end <= loop_begin:
		loop_end = frames
	loop_end = clampi(loop_end, loop_begin + 1, frames)
	var is_loop := force_loop
	var safe_stream_id := stream_id.strip_edges()
	if safe_stream_id.is_empty():
		safe_stream_id = "pcm"
	var codec := "pcm_s16le" if is_pcm16 else "bth_ima_adpcm4"
	var stream_key := "%s|%s|sr%d|ch%d|bytes%d|loop%d:%d" % [safe_stream_id, codec, sample_rate, channels, data.size(), loop_begin, loop_end]
	var registered := bool(_registered_pcm_keys.get(stream_key, false))
	var payload := {
		"key": stream_key,
		"sample_rate": sample_rate,
		"channels": channels,
		"codec": codec,
		"frames": frames,
		"volume_db": volume_db,
		"pitch": clampf(pitch, 0.35, 2.5),
		"loop": is_loop,
		"loop_id": loop_id,
		"loop_begin_frame": loop_begin,
		"loop_end_frame": loop_end,
		"registered": registered,
	}
	if not registered:
		var preencoded := str(wav.get_meta(PCM_BASE64_META, ""))
		if preencoded.is_empty():
			_synchronous_payload_encodes += 1
			preencoded = Marshalls.raw_to_base64(data)
		else:
			_preencoded_payload_hits += 1
		payload["data"] = preencoded
	return payload


static func prepare_pcm_stream_for_bridge(stream: AudioStream) -> bool:
	if not (stream is AudioStreamWAV):
		return false
	var wav := stream as AudioStreamWAV
	if not [AudioStreamWAV.FORMAT_16_BITS, AudioStreamWAV.FORMAT_IMA_ADPCM].has(wav.format) or wav.data.is_empty():
		return false
	if not str(wav.get_meta(PCM_BASE64_META, "")).is_empty():
		return true
	wav.set_meta(PCM_BASE64_META, Marshalls.raw_to_base64(wav.data))
	return true


static func _mark_pcm_registered(payload: Dictionary) -> void:
	if payload.has("data"):
		_registered_pcm_keys[str(payload.get("key", ""))] = maxi(0, int(payload.get("frames", 0))) * maxi(1, int(payload.get("channels", 1))) * 4


static func _tracked_pcm_stats() -> Dictionary:
	var bytes := 0
	for value in _registered_pcm_keys.values():
		bytes += int(value)
	return {
		"count": _registered_pcm_keys.size(),
		"bytes": bytes,
		"budget_bytes": _bridge_pcm_budget_bytes,
		"keys": _registered_pcm_keys.keys(),
		"actual": false,
	}


static func _actual_pcm_stats() -> Dictionary:
	if not available() or not _bridge_ready():
		return _tracked_pcm_stats()
	var parsed := _parse_bridge_pcm_result(_bridge_interface.pcmStats())
	return _validated_actual_pcm_stats(parsed.get("stats", parsed))


static func _validated_actual_pcm_stats(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return _tracked_pcm_stats()
	var stats := value as Dictionary
	for field in ["count", "bytes", "budget_bytes", "keys"]:
		if not stats.has(field):
			return _tracked_pcm_stats()
	if not _valid_nonnegative_integer(stats.get("count")) \
		or not _valid_nonnegative_integer(stats.get("bytes")) \
		or not _valid_nonnegative_integer(stats.get("budget_bytes")) \
		or typeof(stats.get("keys")) != TYPE_ARRAY:
		return _tracked_pcm_stats()
	var count := int(stats.get("count"))
	var byte_count := int(stats.get("bytes"))
	var budget_bytes := int(stats.get("budget_bytes"))
	if budget_bytes != _bridge_pcm_budget_bytes:
		return _tracked_pcm_stats()
	if (count == 0) != (byte_count == 0):
		return _tracked_pcm_stats()
	var retained_keys: Dictionary = {}
	for key_value in (stats.get("keys") as Array):
		if typeof(key_value) != TYPE_STRING:
			return _tracked_pcm_stats()
		var key := str(key_value)
		if key.is_empty() or retained_keys.has(key):
			return _tracked_pcm_stats()
		retained_keys[key] = true
	if retained_keys.size() != count:
		return _tracked_pcm_stats()
	var keys: Array = retained_keys.keys()
	keys.sort()
	return {
		"count": count,
		"bytes": byte_count,
		"budget_bytes": budget_bytes,
		"keys": keys,
		"actual": true,
	}


static func _valid_nonnegative_integer(value: Variant) -> bool:
	if not [TYPE_INT, TYPE_FLOAT].has(typeof(value)):
		return false
	var numeric := float(value)
	return numeric >= 0.0 and numeric == floor(numeric) and numeric <= 9007199254740991.0


static func _parse_bridge_pcm_result(value: Variant) -> Dictionary:
	var parsed: Variant = value
	if typeof(value) == TYPE_STRING:
		parsed = JSON.parse_string(str(value))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return (parsed as Dictionary).duplicate(true)


static func _sync_registered_pcm_from_result(result: Dictionary) -> void:
	var stats := _validated_actual_pcm_stats(result.get("stats", result))
	if not bool(stats.get("actual", false)):
		return
	var keys_value: Variant = stats.get("keys", [])
	if typeof(keys_value) != TYPE_ARRAY:
		return
	var retained: Dictionary = {}
	for key_value in (keys_value as Array):
		var key := str(key_value)
		retained[key] = int(_registered_pcm_keys.get(key, 0))
	_registered_pcm_keys = retained


static func wav_has_signal(wav: AudioStreamWAV) -> bool:
	var data := wav.data
	var size := data.size()
	if size <= 0:
		return false
	var edge_count := mini(size, 256)
	for index in range(edge_count):
		if int(data[index]) != 0:
			return true
	var suffix_start := maxi(edge_count, size - 256)
	for index in range(suffix_start, size):
		if int(data[index]) != 0:
			return true
	var interior_count := suffix_start - edge_count
	if interior_count <= 0:
		return false
	var sample_count := mini(256, interior_count)
	var step := maxi(1, int(interior_count / sample_count))
	var index := edge_count
	var checked := 0
	while index < suffix_start and checked < sample_count:
		if int(data[index]) != 0:
			return true
		index += step
		checked += 1
	return false


static func _record_bridge_call(kind: String, byte_count: int) -> void:
	_call_counts[kind] = int(_call_counts.get(kind, 0)) + 1
	_payload_bytes += maxi(0, byte_count)
