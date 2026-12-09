"""Setting and etched detail for each of the twelve pack illustrations."""

# These pass behind the foreground drawing. The shapes are die-trimmed with
# the same art as the main subject without a separate background rectangle.
SETTINGS = {
    "roadside/blue": """
<path d="M0 111 61 87l17-54 41 2 12-30 106 11-17 92L94 195 0 189z" fill="SPOT" opacity=".53"/>
<path d="M5 125 66 103m-55 33 61-24m-60 38 74-33m-73 45 48-24" stroke="PAPER" stroke-width="1.3" opacity=".67"/>
""",
    "roadside/copper": """
<path d="M15 16 115 4l97 41 131-25 17 38-62 41L21 82 0 64z" fill="SPOT" opacity=".66"/>
<path d="M23 40q153-8 261 48M12 50q151-13 261 53M6 60q151-15 256 55" stroke="PAPER" stroke-width="1.4" fill="none" opacity=".63"/>
""",
    "roadside/ivory": """
<path d="M5 75 72 47l23 4 64-36 45 11 55-12 38 18 63-18v50L95 107 22 106z" fill="SPOT" opacity=".72"/>
<path d="M13 82l54-24 41 5 54-34 41 9m-23 113-148 80m148-95-153 62" fill="none" stroke="PAPER" stroke-width="1.4" opacity=".62"/>
""",
    "roadside/original": """
<path d="M0 215 88 193l240 2 32 25v46l-77-21L2 266z" fill="INK" opacity=".73"/>
<path d="m20 234 139-29m-129 38 163-35M216 207l117 21" stroke="PAPER" stroke-width="2" opacity=".36"/>
""",
    "neon/blue": """
<path d="M13 162 105 147l45-39 117-17 93 19v114L12 268 1 244z" fill="SPOT" opacity=".40"/>
<path d="M7 251 123 193l230-36v99l-184 19-65-4z" fill="INK"/>
<path d="m91 201 43-28 203-28 13 9-209 32-41 24m111 33 142-25m-144 35 34-6" stroke="ACCENT" stroke-width="3" fill="none"/>
<path d="m165 205 28-7v28l-28 7zM206 196l20-6v24l-20 5zM242 188l21-6v23l-21 5zM278 181l19-5v18l-19 6z" fill="METAL"/>
<path d="M166 237l178-36" fill="none" stroke="PAPER" stroke-width="1.5"/>
""",
    "neon/copper": """
<path d="M4 172 47 142l106 4 43-21 135-14 29 16v135l-52-6-103 20L49 258z" fill="INK"/>
<path d="m0 197 109-29 120-18 131-12v46l-115 37-49 50-126-18z" fill="SPOT" opacity=".54"/>
<path d="m31 232 72-38 124 31-86 42z" fill="PAPER" opacity=".81"/>
<path d="m40 233 68-32 104 27-71 31z" stroke="ACCENT" stroke-width="1.5" fill="none"/>
<path d="m49 182 87-19m115 39 97-31m-59 40 59-22" stroke="PAPER" stroke-width="2" fill="none" opacity=".56"/>
""",
    "neon/ivory": """
<path d="M17 90 79 34l102-20 148 65 26 51v117l-69 29-236-8-49-20z" fill="SPOT" opacity=".39"/>
<path d="M28 233v-91q0-45 37-65M314 233V127q0-37-27-61" stroke="ACCENT" stroke-width="4" fill="none"/>
<path d="M9 246 103 229l156-2 81 15 18 24-89 11-223-3z" fill="INK"/>
<path d="m24 259 285-10m-274 18 271-11" stroke="SPOT" stroke-width="2"/>
""",
    "neon/original": """
<path d="M0 183 49 148l34 9 75-71 82-33 40 37 80-49v201l-76 25-164-1L0 236z" fill="SPOT" opacity=".37"/>
<path d="m5 249 165-110 129-72 61 13v167l-121 26-74-4z" fill="INK"/>
<path d="m22 238 101-59 5 61-86 34zm119-66 75-44v27l-75 43zM157 218l54-35v41l-54 30zM234 116l100-48v39l-100 52z" fill="SPOT" opacity=".53"/>
<path d="m32 235 302-161m-255 176 38-23m55-30 35-22m43-32 53-28" stroke="ACCENT" stroke-width="2" fill="none"/>
""",
    "sunday/blue": """
<path d="m18 68 86-36 62 16 50-33 118 48 24 46v130l-57 24-101-5-73 22L13 218z" fill="url(#proof)" opacity=".84"/>
<path d="M5 185 47 139l45-20 14 133-41 15zm278-80 53 20 24-6v128l-77 25z" fill="SPOT" opacity=".56"/>
<path d="M23 217 103 167m-75 62 80-46m202 24 48-24m-41 47 38-24" stroke="INK" stroke-width="1.6" fill="none"/>
""",
    "sunday/copper": """
<path d="m7 82 45-48 78-15 139 35 59 71 32 93-44 49-136 11-123-45L0 171z" fill="url(#proof)" opacity=".81"/>
<path d="m39 230 77-55 92 26-43 74z" fill="SPOT" opacity=".7"/>
<path d="m190 75 116-27m-97 43 107-25m-93 42 97-20m-90 36 105-23" stroke="INK" stroke-width="1.3" opacity=".63"/>
""",
    "sunday/ivory": """
<path d="m0 81 48-37 96 2 68-30 143 44v145l-52 45-127 27-73-21L0 210z" fill="url(#proof)" opacity=".80"/>
<path d="m0 201 149-29 63 25-20 33L17 268 0 259z" fill="ACCENT" opacity=".69"/>
<path d="m16 208 167-30m-167 78 178-32" stroke="PAPER" stroke-width="3" stroke-dasharray="7 6"/>
""",
    "sunday/original": """
<path d="m10 66 75-25 102 12 59-25 108 39v186l-73 21-108-7-152-23L0 198z" fill="url(#proof)" opacity=".9"/>
<path d="m32 75 84-19 117 43-106 76-90-23z" fill="SPOT" opacity=".51"/>
<path d="m16 239 131-104 181-14-1 29-168 18L26 263z" fill="INK" opacity=".63"/>
<path d="m26 106 57-23m-53 34 51-21m-53 35 50-20m-46 30 38-16" stroke="PAPER" stroke-width="1.7" fill="none"/>
""",
}


DETAIL = {
    "roadside/blue": """
<path d="M113 133q33-14 55-8m-29 39 15 6m-78 62 29 13m-35-1 36 16m-46-3 27 13" stroke="PAPER" stroke-width="1.8" fill="none" opacity=".82"/>
<path d="M164 208q12-7 32 4m-14-12 20 9m-8-17 10 4m8 31 11-14m-15 19 16-19" stroke="INK" stroke-width="1.5" fill="none"/>
""",
    "roadside/copper": """
<path d="M120 205q-8 25 8 41m-8-24q2 21 24 32m-4-10q19 11 37 6M169 104q37 12 57 8" stroke="INK" stroke-width="1.6" fill="none" opacity=".64"/>
<path d="m245 111 11-12m-26 60 8-10m-30 35 6-11m-24 29 7-8m-35 29 9 7" stroke="PAPER" stroke-width="3" fill="none"/>
""",
    "roadside/ivory": """
<path d="m132 163 32-11 29 8m-94 28 19-8m-20 12 16-5m136 34 46-10m-32 19 68-16" stroke="PAPER" stroke-width="1.6" fill="none"/>
<path d="M179 125q8-18 22-27m-121 115q7-11 11-12m-5 43 12 2" stroke="SPOT" stroke-width="2.8" fill="none"/>
""",
    "roadside/original": """
<path d="M128 52q20-24 45-20m-49 26-6 69m5 1 1 14m11 24q12 17 34 18m-16 9 24 4m-58 37 36 13m54-10 21-13" stroke="PAPER" stroke-width="2" fill="none" opacity=".73"/>
""",
    "neon/blue": """
<path d="m202 119 25 27 17-27m-29 28-16 19m30-17 30 11m5-2 28 8m-68 57 70-19m-80 25 92-24" stroke="METAL" stroke-width="2" fill="none"/>
<path d="m197 82 12 24m66 108 31-11m-135 36 34-10" stroke="PAPER" stroke-width="2.4" fill="none"/>
""",
    "neon/copper": """
<path d="M65 58q39-20 84-18m-77 17q34-12 57-11m46 135 10 12m67 50-43-5m-26-30v10" stroke="PAPER" stroke-width="2.8" fill="none"/>
<path d="M126 119q24 13 53 15m-43-9 26 17m11-1 15 6" stroke="METAL" stroke-width="2" fill="none"/>
""",
    "neon/ivory": """
<path d="M104 96q22-42 56-49m-54 42q10-20 30-34m122 82v73m-9-48v62m-129 10h122m-89-65h54" stroke="PAPER" stroke-width="1.8" fill="none"/>
<path d="m109 233 16-9m107 8 14-9m-87-15h44m-41 6h29" stroke="ACCENT" stroke-width="2" fill="none"/>
""",
    "neon/original": """
<path d="M176 140q44-21 64-58m-28 61q24-22 36-55m-112 142 134-83m-112 96 141-92" stroke="PAPER" stroke-width="2" fill="none"/>
<path d="m179 247 52-31m17-10 50-30m-4-10 30-19" stroke="METAL" stroke-width="2.8" fill="none"/>
""",
    "sunday/blue": """
<path d="m137 100 107 1m-107 7 105 1m-103 8 103 1m-100 7 103 1m-101 6 99 1m-90 24 88-2m-90 8 83-2" stroke="INK" stroke-width="1.25" opacity=".48"/>
<path d="m251 178 29-6 19 12m-46 31 9 19" stroke="PAPER" stroke-width="3" fill="none"/>
""",
    "sunday/copper": """
<path d="m67 76 148-34m-123 60 81-18m-49 82 47-14m-36 46 35-13m51-31 35-12m-48 33 38-14m-100 36 28-11" stroke="INK" stroke-width="1.4" opacity=".56"/>
<path d="m151 221 118-163m-89 121 104-137" fill="none" stroke="PAPER" stroke-width="1.6" opacity=".65"/>
""",
    "sunday/ivory": """
<path d="m57 50 19-18 22-5m52 53q0 28-23 45m38-59q0-19 19-33l18-5m39 49-11 18m-61 124 58-27" stroke="INK" stroke-width="2" fill="none"/>
<path d="m106 183 32-10m-31 19 30-10m-30 18 30-9m-29 19 28-9m51 1 43-17" stroke="PAPER" stroke-width="1.6" fill="none"/>
""",
    "sunday/original": """
<path d="m82 128 90-28m-84 38 69-25m-56 33 52-21m-37 42 48-22m-38 29 46-23m-35 39 46-24m-37 39 48-27m-40 42 49-29m-30-27 86-36m-78 41 75-32m-69 40 72-33" stroke="INK" stroke-width="1.4" opacity=".46"/>
<path d="m181 30 11-8 23-3m-44 36 18-13m11 8 13 1m-53 197 42-32" stroke="PAPER" stroke-width="2" fill="none"/>
""",
}
