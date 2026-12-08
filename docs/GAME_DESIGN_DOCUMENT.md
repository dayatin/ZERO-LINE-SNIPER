# ZERO LINE — Game Design Document (GDD)

- **Document ID:** `DOC-GDD-001`
- **Version:** `0.3.0`
- **Stage / Subphase:** Stage 0, Subphase 0.3
- **Last Updated:** 2026-12-08
- **Traceability:** `REQ-VIS-001`–`002`, `REQ-SNP-001`–`006`, `REQ-LOC-001`–`003`, `REQ-AI-001`–`004`, `REQ-ENV-001`–`004`, `REQ-MOD-001`–`003`, `REQ-CIN-001`–`003`, `REQ-UIX-001`–`002`

---

## 1. High Concept & Original World (*Zero Line*)

### 1.1 Premise & Tone
*Zero Line* is an original, contemporary realistic tactical sniper thriller. Along the **Meridian Corridor**—a fractured stretch of alpine ridges, boreal valleys, coastal logistics ports, arid basins, and industrial border towns—a covert private military syndicate (**Vanguard Directorate**) is weaponizing autonomous relay grids and black-market artillery networks to destabilize regional infrastructure.

You play as **Kaelen Vance** (callsign *Zero-One*), an independent long-range reconnaissance specialist contracted by an international oversight coalition (**Taskforce Meridian**). There are no superhero abilities, X-ray wall hacks, or arcade bullet sponges. Success depends on reconnaissance, patience, environmental reading, precision ballistics, concealment, and clean exfiltration.

### 1.2 Perspective & Player Experience
- **Primary Perspective:** First-person (grounded physical body awareness, true optic eye-box alignment, realistic weapon handling).
- **Optional Tactical Traversal Camera:** Seamless third-person transition option for cover peeking, climbing, and stealth positioning (toggleable in gameplay/realism settings).
- **Cinematic Moments:** Dynamic bullet-follow camera and subtle slow-motion impact framing on qualifying long-range or critical shots (configurable: *Cinematic*, *Critical Only*, *Off*).

---

## 2. Core Tactical Loop

1. **Briefing & Mission Planning:** Review satellite/recon imagery, weather forecast, patrol schedules, insertion/exfiltration routes, and customize rifle, optic, ammunition, camouflage, and field tools.
2. **Infiltration & Positioning:** Traverse terrain using stances, cover, climbing, and camouflage while managing stamina, silhouette, noise, and footprints.
3. **Reconnaissance & Ballistic Preparation:** Use binoculars/spotting scope to identify targets, range distances, read layered wind cues (foliage, dust, snow drift, scope mirage), dial turret elevation/windage, and plan an escape route.
4. **Execution (The Shot):** Control breathing and heart rate, stabilize on bipod or cover, fire, and account for supersonic crack, muzzle report delay, recoil recovery, and bolt cycling.
5. **Consequence, Relocation & Exfiltration:** Evade enemy acoustic triangulation, counter-sniper sweeps, and forensic investigation; relocate to secondary nests or exfiltrate cleanly.

---

## 3. Core Gameplay Systems

### 3.1 Ballistics, Optics & Weapon Handling (`REQ-SNP-001`–`006`)
- **6-DOF Ballistic Simulation:** Real-time RK4 solver modeling muzzle velocity, G1/G7 aerodynamic drag, gravity, altitude/temperature/humidity air density, layered 3D wind vectors, and optional Coriolis/spin-drift realism tiers.
- **Optics:** First-Focal-Plane (FFP) and Second-Focal-Plane (SFP) MIL/MOA reticles, variable magnification (`1-8x`, `4-16x`, `5-25x`, `6-36x`), `0.1 MIL` / `0.25 MOA` turret clicks, lens glint risk when facing sunlit observation sectors, and thermal/night-vision clip-ons with realistic battery/weather trade-offs.
- **Handling & Ergonomics:** Heart-rate/exertion sway, rhythmic breathing hold, stance stability multipliers (standing `1.0x`, crouch `0.65x`, prone `0.35x`, bipod/braced `0.15x`), authentic bolt-action cycling, tactical vs. empty reloads, and weapon barrel collision near tight cover.
- **Ammunition Matrix:**
  - *Match-Grade Ball:* Balanced G7 BC, supersonic crack (`~860 m/s`), predictable wind bucking.
  - *Armor-Piercing (AP):* High penetration through light cover, vehicle glass, and body armor; heavier recoil.
  - *Subsonic (`~315 m/s`):* Eliminates supersonic crack when paired with a suppressor; severe drop and wind drift beyond `200 m`.
  - *Heavy Magnum (`.338` / `.50`-class original designations):* Extreme-range (`800–1500+ m`) and anti-materiel capability with loud acoustic signature and heavy mobility penalty.

### 3.2 Four Innovative Simulation Pillars (`REQ-VIS-002`)
1. **Layered Micro-Climate Wind Corridors:** Wind is not a single global constant; ridges funnel gusts, valleys shear across elevation bands, and coastal fronts shift over time. Players read wind diegetically through foliage sway, blowing dust/snow, flags, and **scope thermal mirage shimmer**.
2. **Acoustic Triangulation & Sound-Delay Ballistics:** Distant targets hear the supersonic bullet crack *before* the muzzle report (`343 m/s`). Unsuppressed shots from the same nest allow enemy squads to narrow the shooter's bearing cone progressively with each repeat shot.
3. **Forensic Trace & Counter-Sniper Hunter-Killers:** Ejected brass casings, footprints in mud/snow, disturbed nests, and missing patrols can be discovered by enemy recon teams, triggering dynamic counter-sniper deployments, smoke screens, mortar/drone sweeps, or patrol reroutes.
4. **Dynamic Regional Persistence:** Destroying a radar relay, fuel depot, or patrol garrison in one operation alters enemy equipment, reinforcement response times, and alert posture in linked regional missions.

### 3.3 Character Locomotion & Stealth (`REQ-LOC-001`–`003`)
- Full movement suite: walk, jog, sprint, crouch, prone, crawl, supine/roll, directional leaning, mantling, climbing, vaulting, and full-body/foot IK terrain adaptation.
- **Stealth Index:** Continuous real-time visibility calculation combining posture silhouette, movement speed, lighting/shadow, weather fog/rain, biome-matched camouflage/ghillie rating, and foliage occlusion.

### 3.4 NPC AI & Squad Tactics (`REQ-AI-001`–`004`)
- **Cognitive State Machine:** `Unaware -> Curious/Suspicious -> Investigating -> Alerted/Searching -> Combat -> Suppressed/Pinned -> Retreating/Regrouping`.
- **Memory & Communication:** NPCs remember last-seen positions, missing squadmates, and heard shot sectors; they communicate via vocal callouts, hand signals, flares, and radio relays (disruptable by eliminating radio operators or comms relays).
- **Counter-Sniper & Tactical Behaviors:** Bounding overwatch, flanking maneuvers, smoke grenades to break line-of-sight, casualty checks, cover fire, and dedicated enemy marksmen scanning high-ground perches for scope glint.

---

## 4. Original Weapon & Equipment Roster (Baseline)

All designations, silhouettes, and industrial designs are 100% original (`REQ-VIS-001`):

| Category | Original Designation | Role / Characteristics |
| --- | --- | --- |
| **Bolt-Action Precision Rifle** | `MR-762 Talon` | Balanced `7.62 mm` tactical bolt-action; modular rail, suppressor-ready, `100–800 m` sweet spot. |
| **Long-Range Magnum Rifle** | `VX-338 Meridian` | High-BC `.338`-class precision chassis; dominates `600–1400 m` alpine/desert engagements. |
| **Semi-Auto DMR** | `K14-S Vesper` | Fast follow-up shots, moderate recoil, ideal for urban/coastal mid-range (`100–500 m`). |
| **Integrally Suppressed Subsonic** | `S-90 Whisper` | Dedicated ultra-quiet infiltration rifle (`< 250 m`), zero sonic crack, high drop. |
| **Anti-Materiel Rifle** | `AM-127 Bastion` | Heavy `12.7 mm` platform for vehicles, radar dishes, and fortified cover; heavy weight/noise. |
| **Tactical Sidearm** | `P-9C Kestrel` | Compact suppressed close-quarters backup pistol for emergency infiltration defense. |
| **Field Tools** | Rangefinding Binoculars, Pocket Anemometer, Ballistic DOPE Card, Acoustic Decoy, Trip-Mine, Ghillie Wrap, Climbing Anchor | Recon, wind-reading, stealth diversion, and vertical positioning. |

---

## 5. Living Environments & 10-Biome Matrix (`REQ-ENV-001`–`004`)

| Biome | Signature Gameplay & Ballistic Factors | Dynamic Weather Pool |
| --- | --- | --- |
| **1. Boreal Forest** | Dense foliage occlusion, dappled light, wildlife alarms, pine-needle stealth | Clear, Mist, Heavy Rain, Wind |
| **2. Tropical Jungle** | High humidity (air density shift), thick canopy, close-mid ambush lanes, mud tracks | Humid Clear, Monsoon Rain, Fog |
| **3. Alpine Mountains** | High altitude (thinner air, flatter trajectory), steep elevation angles, valley wind shear | Clear, High Wind, Blizzard, Low Cloud |
| **4. Arid Desert / Canyon** | Intense thermal mirage (wind read), long `1000 m+` sightlines, canyon acoustic echo | Harsh Sun, Heat Haze, Sandstorm |
| **5. Sub-Arctic Snow** | High-contrast footprints, snow camouflage critical, breath vapor, cold air density | Overcast, Light Snow, Whiteout |
| **6. Rural Villages** | Civilian routines, wooden penetration, rooftops, narrow sightlines, dog/livestock alerts | Dawn Fog, Clear, Rain, Dusk |
| **7. Dense Cities** | Vertical rooftops, interior windows, glass ballistics, urban echo triangulation | Clear, Overcast, Night Rain, Smog |
| **8. Industrial Complexes** | Steel ricochets, machinery noise masking shots, fuel/power sabotage targets | Overcast, Fog, Rain, Night |
| **9. Detailed Interiors** | Close-quarters transitions, lighting switches, breachable doors, tight barrel clearance | Interior Lighting / Power Outage |
| **10. Coastal Ports** | Strong crosswind gusts, sea spray/fog, moving vessels, lighthouse/crane vantage points | Coastal Gale, Sea Fog, Clear, Storm |

---

## 6. Game Modes, Progression & Extensibility (`REQ-MOD-001`–`003`)

- **Campaign:** Linked narrative operations across the Meridian Corridor with dynamic regional persistence.
- **Tactical Missions & Dynamic Contracts:** Replayable high-value target, sabotage, recon, and ghost-infiltration contracts with randomized weather/patrol modifiers.
- **Stealth & Survival Operations:** Limited ammo/supplies, heightened forensic tracking, and relentless hunter-killer pursuit.
- **Firing Range & Ballistic Training:** Interactive 50–1500 m proving ground with live wind-tunnel indicators, trajectory visualization, and zeroing drills.
- **Challenges, Replay & Photo Mode:** Precision timed/wind challenges, post-shot ballistic telemetry replay, and free-cam photo mode.
- **Stage 9 Expansion:** Seamless open-world borderland sectors, data-driven Scenario Editor, and Modding SDK (enabled only after Stage 1–8 core quality gates pass).

---

## 7. Multi-Device UX & Accessibility (`REQ-XPL-002`, `REQ-UIX-001`–`002`)

- **Desktop / Laptop:** Minimalist diegetic HUD (DOPE card on demand, clean MIL reticle, radial quick-tool wheel), full KB+M + controller auto-glyph switching.
- **Tablet:** Split-thumb ergonomic touch controls + larger recon map/DOPE dock + full Bluetooth controller support.
- **Mobile Phone:** Native thumb-zone layout (repositionable fire, hold-breath, zoom slider, zero +/- buttons, pinch-to-zoom, optional gyro fine-aiming during ADS), safe-area/notch compliance, crisp legible typography.
- **Accessibility:** Colorblind-safe HUD/reticle palettes (Deuteranopia, Protanopia, Tritanopia, High-Contrast), remappable controls, hold/toggle stance & ADS, scalable subtitles with directional visual sound indicators, motion-blur/camera-shake toggles, and granular ballistic assist sliders (*Authentic*, *Tactical*, *Guided*).
