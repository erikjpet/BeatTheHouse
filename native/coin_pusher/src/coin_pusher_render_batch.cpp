#include "coin_pusher_native_core.h"

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/vector2.hpp>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <unordered_map>
#include <vector>

using namespace godot;

namespace {
constexpr double REAR_WIDTH_FACTOR = 0.78;
constexpr double PLAYFIELD_X = 52.0, PLAYFIELD_Y = 70.0;
constexpr double PLAYFIELD_WIDTH = 796.0, PLAYFIELD_HEIGHT = 276.0;
constexpr double COIN_RY = 12.0, Z_LAYER_OFFSET = 10.0;
constexpr int64_t BATCH_CAPACITY = 600;
constexpr double ROTATIONS[4] = {-0.12, -0.04, 0.04, 0.12};

double clampd(double value, double minimum, double maximum) {
  return std::max(minimum, std::min(maximum, value));
}

double lerpd(double from, double to, double weight) {
  return from + (to - from) * weight;
}

Vector2 project(double x, double y, double z, double world_width,
                double world_back_y, double coin_height) {
  const double depth = clampd(y / world_back_y, 0.0, 1.0);
  const double width_factor = lerpd(1.0, REAR_WIDTH_FACTOR, depth);
  const double center_x = PLAYFIELD_X + PLAYFIELD_WIDTH * 0.5;
  const double screen_x = center_x +
                          (x / world_width - 0.5) * PLAYFIELD_WIDTH * 0.91 *
                              width_factor;
  const double screen_y = PLAYFIELD_Y + PLAYFIELD_HEIGHT - 8.0 -
                          depth * PLAYFIELD_HEIGHT * 0.34 -
                          z / coin_height * Z_LAYER_OFFSET;
  return Vector2(screen_x, screen_y);
}

Vector2 project_board(const Dictionary &board, double x, double z,
                      double world_width, double world_back_y,
                      double coin_height) {
  const double bottom = board.get("z_bottom", 3600.0);
  const double top = std::max(bottom + 1.0,
                              double(board.get("z_top", 24000.0)));
  const double weight = clampd((z - bottom) / (top - bottom), 0.0, 1.0);
  const Vector2 landing = project(x, board.get("y", 78000.0), bottom,
                                  world_width, world_back_y, coin_height);
  return Vector2(landing.x, lerpd(landing.y, PLAYFIELD_Y + COIN_RY + 10.0,
                                  weight));
}

// One 2D MultiMesh instance stores two transform rows followed by RGBA.
void write_instance(float *out, const Vector2 &point, const Color &color,
                    double rotation, double scale) {
  const double c = std::cos(rotation) * scale;
  const double s = std::sin(rotation) * scale;
  out[0] = c;
  out[1] = -s;
  out[2] = 0.0f;
  out[3] = point.x;
  out[4] = s;
  out[5] = c;
  out[6] = 0.0f;
  out[7] = point.y;
  out[8] = color.r;
  out[9] = color.g;
  out[10] = color.b;
  out[11] = color.a;
}
} // namespace

Dictionary CoinPusherNativeCore::build_live_render_batch(
    const Dictionary &config, const Array &current, const Array &previous,
    double alpha) const {
  const int64_t count = std::min<int64_t>(BATCH_CAPACITY, current.size());
  const double safe_alpha = clampd(alpha, 0.0, 1.0);
  const double world_width = std::max(1.0, double(config.get("world_width", 100000.0)));
  const double world_back_y = std::max(1.0, double(config.get("world_back_y", 78000.0)));
  const double coin_height = std::max(1.0, double(config.get("coin_height", 950.0)));
  const double coin_radius = std::max(1.0, double(config.get("coin_radius", 2350.0)));
  const Dictionary board = config.get("board", Dictionary());
  const int64_t board_y = board.get("y", 0);
  const double board_bottom = board.get("z_bottom", 0.0);
  const Dictionary body_colors = config.get("body_colors", Dictionary());
  const String default_text = body_colors.get("default", "#c9c5b8");
  const Color default_color =
      Color::from_string(default_text, Color(0.788, 0.773, 0.722));
  const auto color_for = [&](const String &kind) {
    return Color::from_string(String(body_colors.get(kind, default_text)), default_color);
  };
  const String coin{"coin"};
  const Color coin_color = color_for(coin);

  // Reuse Godot keys across both snapshots for the duration of the batch.
  const Variant id_key{"id"}, kind_key{"kind"}, rest_key{"rest_state"};
  const Variant x_key{"x"}, y_key{"y"}, z_key{"z"}, radius_key{"radius"};
  struct DrawOrder {
    int64_t index;
    int64_t depth;
    String id;
  };
  std::vector<DrawOrder> order;
  order.reserve(current.size());
  bool aligned = safe_alpha < 0.999 && previous.size() == current.size();
  for (int64_t i = 0; i < current.size(); ++i) {
    const Dictionary body = current[i];
    const String id = body.get(id_key, "");
    const int64_t depth =
        int64_t(body.get(y_key, 0)) * 100000 - int64_t(body.get(z_key, 0));
    order.push_back({i, depth, id});
    if (aligned) {
      const Dictionary before = previous[i];
      aligned = id == String(before.get(id_key, ""));
    }
  }
  Dictionary previous_by_id;
  if (safe_alpha < 0.999 && !aligned) {
    for (int64_t i = 0; i < previous.size(); ++i) {
      Dictionary body = previous[i];
      previous_by_id[String(body.get(id_key, ""))] = body;
    }
  }

  std::sort(order.begin(), order.end(), [](const DrawOrder &a, const DrawOrder &b) {
    return a.depth != b.depth ? a.depth > b.depth : a.id < b.id;
  });

  PackedFloat32Array buffer;
  // The resized MultiMesh buffer stays private until every instance is packed.
  if (buffer.resize(count * 12) != 0)
    return Dictionary();
  float *instances = count > 0 ? buffer.ptrw() : nullptr;
  Array shadows, features;
  for (int64_t instance = 0; instance < count; ++instance) {
    const DrawOrder &entry = order[size_t(instance)];
    const int64_t body_index = entry.index;
    Dictionary body = current[body_index];
    const String &id = entry.id;
    const String kind = body.get(kind_key, coin);
    const bool is_coin = kind == coin;
    double x = int64_t(body.get(x_key, 0));
    double y = int64_t(body.get(y_key, 0));
    double z = int64_t(body.get(z_key, 0));
    if (safe_alpha < 0.999) {
      Dictionary prior = aligned ? Dictionary(previous[body_index])
                                 : Dictionary(previous_by_id.get(id, body));
      x = lerpd(int64_t(prior.get(x_key, body.get(x_key, 0))), x, safe_alpha);
      y = lerpd(int64_t(prior.get(y_key, body.get(y_key, 0))), y, safe_alpha);
      z = lerpd(int64_t(prior.get(z_key, body.get(z_key, 0))), z, safe_alpha);
    }
    const bool falling = String(body.get(rest_key, "")) == "falling";
    const bool on_board = falling &&
                          std::abs(int64_t(std::round(y)) - board_y) <=
                              int64_t(body.get(radius_key, 2350)) &&
                          z >= board_bottom;
    const Vector2 point = on_board
                              ? project_board(board, x, z, world_width,
                                              world_back_y, coin_height)
                              : project(x, y, z, world_width, world_back_y,
                                        coin_height);
    const Color color = is_coin ? coin_color : color_for(kind);
    const int64_t frame = ((id.hash() % 4) + 4) % 4;
    const double rotation = ROTATIONS[frame];
    const double depth_scale =
        lerpd(1.0, REAR_WIDTH_FACTOR, clampd(y / world_back_y, 0.0, 1.0));
    const double visual_scale =
        depth_scale * double(body.get(radius_key, int64_t(coin_radius))) /
        coin_radius;
    write_instance(instances + instance * 12, point, color, rotation, visual_scale);
    if (falling) {
      const Vector2 shadow_point =
          on_board && z > board_bottom + coin_height
              ? project_board(board, x, z, world_width, world_back_y,
                              coin_height)
              : project(x, y, board_bottom, world_width, world_back_y,
                        coin_height);
      Dictionary shadow;
      shadow["point"] = shadow_point;
      shadow["scale"] = visual_scale;
      shadows.append(shadow);
    }
    if (!is_coin) {
      Dictionary feature;
      feature["kind"] = kind;
      feature["body_id"] = id;
      feature["point"] = point;
      features.append(feature);
    }
  }
  Dictionary result;
  result["count"] = count;
  result["buffer"] = buffer;
  result["shadows"] = shadows;
  result["features"] = features;
  return result;
}

Dictionary CoinPusherNativeCore::build_live_render_batch_packed(
    const Dictionary &config, const PackedInt64Array &current,
    const PackedInt64Array &previous, double alpha) const {
  constexpr int64_t STRIDE = 9;
  struct PackedBody {
    int64_t id = 0, id_hash = 0, x = 0, y = 0, z = 0, radius = 2350,
            flags = 0, kind = 0;
  };
  auto decode = [](const int64_t *source, int64_t index) {
    const int64_t offset = index * STRIDE;
    PackedBody body;
    body.id = source[offset];
    body.id_hash = source[offset + 1];
    body.x = source[offset + 2];
    body.y = source[offset + 3];
    body.z = source[offset + 4];
    body.radius = source[offset + 5];
    body.flags = source[offset + 6];
    body.kind = source[offset + 7];
    return body;
  };
  const int64_t source_count = current.size() / STRIDE;
  const int64_t count = std::min<int64_t>(BATCH_CAPACITY, source_count);
  if (count <= 0 || current.size() % STRIDE != 0)
    return Dictionary();
  const double safe_alpha = clampd(alpha, 0.0, 1.0);
  const double world_width = std::max(1.0, double(config.get("world_width", 100000.0)));
  const double world_back_y = std::max(1.0, double(config.get("world_back_y", 78000.0)));
  const double coin_height = std::max(1.0, double(config.get("coin_height", 950.0)));
  const double coin_radius = std::max(1.0, double(config.get("coin_radius", 2350.0)));
  const Dictionary board = config.get("board", Dictionary());
  const int64_t board_y = board.get("y", 0);
  const double board_bottom = board.get("z_bottom", 0.0);
  const Dictionary body_colors = config.get("body_colors", Dictionary());
  const String kind_names[] = {"coin", "rider", "puck", "fragment", "other"};
  Color kind_colors[5];
  const Color default_color = Color::from_string(String(body_colors.get("default", "#c9c5b8")), Color(0.788, 0.773, 0.722));
  for (int i = 0; i < 4; ++i)
    kind_colors[i] = Color::from_string(String(body_colors.get(kind_names[i], body_colors.get("default", "#c9c5b8"))), default_color);
  kind_colors[4] = default_color;

  const int64_t *now = current.ptr();
  const int64_t *before = previous.is_empty() ? nullptr : previous.ptr();
  std::vector<PackedBody> bodies(static_cast<size_t>(source_count), PackedBody{});
  for (int64_t i = 0; i < source_count; ++i)
    bodies[size_t(i)] = decode(now, i);
  bool aligned = safe_alpha < 0.999 && previous.size() == current.size();
  if (aligned) {
    for (int64_t i = 0; i < source_count; ++i) {
      if (before[i * STRIDE] != bodies[size_t(i)].id) {
        aligned = false;
        break;
      }
    }
  }
  std::unordered_map<int64_t, PackedBody> previous_by_id;
  if (safe_alpha < 0.999 && !aligned && previous.size() % STRIDE == 0) {
    const int64_t previous_count = previous.size() / STRIDE;
    previous_by_id.reserve(size_t(previous_count));
    for (int64_t i = 0; i < previous_count; ++i) {
      PackedBody body = decode(before, i);
      previous_by_id[body.id] = body;
    }
  }
  std::vector<int64_t> order(static_cast<size_t>(source_count), int64_t(0));
  for (int64_t i = 0; i < source_count; ++i)
    order[size_t(i)] = i;
  std::sort(order.begin(), order.end(), [&bodies](int64_t ai, int64_t bi) {
    const PackedBody &a = bodies[size_t(ai)], &b = bodies[size_t(bi)];
    const int64_t ak = a.y * 100000 - a.z, bk = b.y * 100000 - b.z;
    return ak != bk ? ak > bk : a.id < b.id;
  });

  PackedFloat32Array buffer;
  // The resized MultiMesh buffer stays private until every instance is packed.
  if (buffer.resize(count * 12) != 0)
    return Dictionary();
  float *instances = count > 0 ? buffer.ptrw() : nullptr;
  Array shadows, features;
  for (int64_t instance = 0; instance < count; ++instance) {
    const int64_t body_index = order[size_t(instance)];
    const PackedBody &body = bodies[size_t(body_index)];
    double x = body.x, y = body.y, z = body.z;
    if (safe_alpha < 0.999) {
      PackedBody prior = body;
      if (aligned)
        prior = decode(before, body_index);
      else {
        auto found = previous_by_id.find(body.id);
        if (found != previous_by_id.end())
          prior = found->second;
      }
      x = lerpd(prior.x, x, safe_alpha);
      y = lerpd(prior.y, y, safe_alpha);
      z = lerpd(prior.z, z, safe_alpha);
    }
    const bool falling = (body.flags & 1) != 0;
    const bool on_board = falling && std::abs(int64_t(std::round(y)) - board_y) <= body.radius && z >= board_bottom;
    const Vector2 point = on_board ? project_board(board, x, z, world_width, world_back_y, coin_height) : project(x, y, z, world_width, world_back_y, coin_height);
    const int kind_index = int(std::min<int64_t>(4, std::max<int64_t>(0, body.kind)));
    const Color color = kind_colors[kind_index];
    const int64_t frame = ((body.id_hash % 4) + 4) % 4;
    const double rotation = ROTATIONS[frame];
    const double depth_scale = lerpd(1.0, REAR_WIDTH_FACTOR, clampd(y / world_back_y, 0.0, 1.0));
    const double visual_scale = depth_scale * double(body.radius) / coin_radius;
    write_instance(instances + instance * 12, point, color, rotation, visual_scale);
    if (falling) {
      const Vector2 shadow_point = on_board && z > board_bottom + coin_height ? project_board(board, x, z, world_width, world_back_y, coin_height) : project(x, y, board_bottom, world_width, world_back_y, coin_height);
      Dictionary shadow;
      shadow["point"] = shadow_point;
      shadow["scale"] = visual_scale;
      shadows.append(shadow);
    }
    if (kind_index > 0) {
      Dictionary feature;
      feature["kind"] = kind_names[kind_index];
      feature["body_id_number"] = body.id;
      feature["point"] = point;
      features.append(feature);
    }
  }
  Dictionary result;
  result["count"] = count;
  result["buffer"] = buffer;
  result["shadows"] = shadows;
  result["features"] = features;
  result["packed"] = true;
  return result;
}
