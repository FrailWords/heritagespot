#!/usr/bin/env python3
"""
Builds the small sample database bundled in this public repo, so
`flutter run` works out of the box without the real (private) dataset.

Schema matches the private export pipeline exactly — see CONTRIBUTING.md
for the full site JSON shape if you're proposing a new site.

Usage:
    python3 scripts/build_sample_db.py

Output:
    mobile/assets/heritage_spot.db.gz
"""

import gzip
import json
import os
import sqlite3

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUTPUT_DB = os.path.join(SCRIPT_DIR, "heritage_spot.db")
OUTPUT_GZ = os.path.join(SCRIPT_DIR, "..", "mobile", "assets", "heritage_spot.db.gz")

LANG = "eng_Latn"

SITES = [
    {
        "id": "taj_mahal",
        "type": "monument",
        "type_group": "monuments_heritage",
        "tradition": "islamic",
        "state_id": "uttar_pradesh",
        "data": {
            "name": "Taj Mahal",
            "type": "monument",
            "type_group": "monuments_heritage",
            "tradition": "islamic",
            "location": {
                "latitude": 27.1751,
                "longitude": 78.0421,
                "elevation": 171,
                "address": "Dharmapuri, Forest Colony, Tajganj, Agra, Uttar Pradesh 282001",
                "directional_significance": {
                    "north": "Yamuna River",
                    "south": "Main entrance and gardens",
                    "east": "Mehtab Bagh gardens across the river",
                    "west": "Taj Ganj neighborhood",
                },
                "nearby_landmarks": ["Agra Fort", "Mehtab Bagh"],
            },
            "history": {
                "origin": "Commissioned in 1632 by Mughal emperor Shah Jahan as a mausoleum for his wife Mumtaz Mahal.",
                "key_events": [
                    {
                        "date": "1632",
                        "event": "Construction begins",
                        "significance": "Marks the start of one of the most ambitious Mughal building projects.",
                    }
                ],
                "mythology": [],
            },
            "architecture": {
                "style": "Mughal architecture",
                "main_structures": [
                    {
                        "name": "Main Mausoleum",
                        "description": "White marble dome flanked by four minarets.",
                        "significance": "Considered the finest example of Mughal architecture.",
                        "features": ["Central dome", "Four minarets", "Marble inlay work"],
                    }
                ],
                "conservation_status": "UNESCO World Heritage Site, actively maintained by the Archaeological Survey of India",
            },
            "deities": [],
            "saints": [],
            "historical_figures": [
                {
                    "name": "Shah Jahan",
                    "title": "Mughal Emperor",
                    "period": "1592-1666",
                    "description": "Commissioned the Taj Mahal in memory of his wife Mumtaz Mahal.",
                    "significance": "Fifth Mughal emperor, known for his architectural patronage.",
                }
            ],
            "visiting_info": {
                "timings": {"daily": {"open": "06:00", "close": "18:30"}},
                "dress_code": {"general": ["No specific dress code"]},
                "guidelines": ["Closed on Fridays", "Security screening at entry"],
                "accessibility": {"general": ["Wheelchair accessible pathways"]},
            },
            "significance": {
                "religious": "",
                "architectural": "Widely regarded as the finest example of Mughal architecture, blending Persian, Islamic, and Indian styles.",
                "cultural": "A universal symbol of love, and one of the New7Wonders of the World.",
                "historical": "Built as a mausoleum, reflecting Mughal-era craftsmanship and patronage.",
                "archaeological": "",
                "educational": "",
                "special_features": ["Perfect symmetry", "Marble that changes color with light"],
            },
            "festivals": [],
            "common_queries": [
                {
                    "question": "What is the best time to visit?",
                    "answer": "Early morning at sunrise, to avoid crowds and heat.",
                    "category": "timings",
                }
            ],
        },
    },
    {
        "id": "meenakshi_temple",
        "type": "temple",
        "type_group": "temples_sacred_sites",
        "tradition": "hindu",
        "state_id": "tamil_nadu",
        "data": {
            "name": "Meenakshi Amman Temple",
            "type": "temple",
            "type_group": "temples_sacred_sites",
            "tradition": "hindu",
            "location": {
                "latitude": 9.9195,
                "longitude": 78.1193,
                "elevation": 101,
                "address": "Madurai Main, Madurai, Tamil Nadu 625001",
                "directional_significance": {},
                "nearby_landmarks": ["Thirumalai Nayakkar Mahal"],
            },
            "history": {
                "origin": "A historic Hindu temple dedicated to Meenakshi, a form of Parvati, and her consort Sundareshwarar, a form of Shiva.",
                "key_events": [],
                "mythology": ["Associated with the legend of the divine marriage of Meenakshi and Sundareshwarar."],
            },
            "architecture": {
                "style": "Dravidian architecture",
                "main_structures": [
                    {
                        "name": "Gopurams",
                        "description": "Fourteen towering gateway towers covered in colorful sculptures.",
                        "significance": "Among the most recognizable examples of Dravidian temple architecture.",
                        "features": ["Intricate carvings", "Vibrant painted sculptures"],
                    }
                ],
                "conservation_status": "Actively maintained, functioning temple",
            },
            "deities": [
                {
                    "name": "Meenakshi",
                    "description": "A form of goddess Parvati, principal deity of the temple.",
                    "significance": "Considered the ruling deity of Madurai.",
                    "forms": ["Parvati"],
                    "special_days": {},
                }
            ],
            "saints": [],
            "historical_figures": [],
            "visiting_info": {
                "timings": {"daily": {"open": "05:00", "close": "21:30"}},
                "dress_code": {"general": ["Traditional attire preferred", "No shorts or sleeveless tops"]},
                "guidelines": ["Photography restricted in inner sanctum"],
                "accessibility": {"general": []},
            },
            "significance": {
                "religious": "One of the most significant Shakti Peethas and Shiva temples in South India.",
                "architectural": "A landmark example of Dravidian temple architecture.",
                "cultural": "Central to Madurai's identity and the annual Meenakshi Thirukalyanam festival.",
                "historical": "",
                "archaeological": "",
                "educational": "",
                "special_features": ["Hall of a Thousand Pillars"],
            },
            "festivals": [
                {
                    "name": "Meenakshi Thirukalyanam",
                    "timing": "April/May (Chithirai month)",
                    "duration": "10 days",
                    "description": "Celebrates the divine marriage of Meenakshi and Sundareshwarar.",
                    "significance": "One of the largest temple festivals in Tamil Nadu.",
                }
            ],
            "common_queries": [],
        },
    },
    {
        "id": "golden_temple_amritsar",
        "type": "gurdwara",
        "type_group": "gurdwaras",
        "tradition": "sikh",
        "state_id": "punjab",
        "data": {
            "name": "Golden Temple (Harmandir Sahib)",
            "type": "gurdwara",
            "type_group": "gurdwaras",
            "tradition": "sikh",
            "location": {
                "latitude": 31.6200,
                "longitude": 74.8765,
                "elevation": 227,
                "address": "Golden Temple Road, Amritsar, Punjab 143006",
                "directional_significance": {},
                "nearby_landmarks": ["Jallianwala Bagh"],
            },
            "history": {
                "origin": "Constructed in the late 16th century, with the foundation laid by Guru Arjan, the fifth Sikh Guru.",
                "key_events": [],
                "mythology": [],
            },
            "architecture": {
                "style": "Sikh architecture",
                "main_structures": [
                    {
                        "name": "Sanctum",
                        "description": "Gold-plated structure surrounded by the Amrit Sarovar (sacred pool).",
                        "significance": "The holiest Gurdwara of Sikhism.",
                        "features": ["Gold plating", "Marble inlay"],
                    }
                ],
                "conservation_status": "Actively maintained by the Shiromani Gurdwara Parbandhak Committee",
            },
            "deities": [],
            "saints": [
                {
                    "name": "Guru Arjan",
                    "description": "Fifth Sikh Guru, who laid the foundation of the temple.",
                    "significance": "Compiled the Adi Granth, the first version of Sikh scripture.",
                    "period": "1563-1606",
                    "special_days": {},
                }
            ],
            "historical_figures": [],
            "visiting_info": {
                "timings": {"daily": {"open": "00:00", "close": "23:59"}},
                "dress_code": {"general": ["Head covering required", "No footwear inside"]},
                "guidelines": ["Free community meals (langar) served to all visitors"],
                "accessibility": {"general": ["Wheelchair accessible"]},
            },
            "significance": {
                "religious": "The holiest shrine in Sikhism.",
                "architectural": "Iconic blend of Mughal and Sikh architectural styles.",
                "cultural": "Runs one of the world's largest free community kitchens, serving all visitors regardless of background.",
                "historical": "",
                "archaeological": "",
                "educational": "",
                "special_features": ["Open on all four sides, symbolizing openness to all"],
            },
            "festivals": [],
            "common_queries": [],
        },
    },
    {
        "id": "qutub_minar",
        "type": "monument",
        "type_group": "monuments_heritage",
        "tradition": "islamic",
        "state_id": "delhi",
        "data": {
            "name": "Qutub Minar",
            "type": "monument",
            "type_group": "monuments_heritage",
            "tradition": "islamic",
            "location": {
                "latitude": 28.5245, "longitude": 77.1855, "elevation": 238,
                "address": "Mehrauli, New Delhi, Delhi 110030",
                "directional_significance": {}, "nearby_landmarks": ["Mehrauli Archaeological Park"],
            },
            "history": {
                "origin": "Construction started in 1192 by Qutb al-Din Aibak.",
                "key_events": [], "mythology": [],
            },
            "architecture": {
                "style": "Indo-Islamic architecture",
                "main_structures": [{"name": "Minar", "description": "73-metre tapering tower.", "significance": "Tallest brick minaret in the world.", "features": ["Five distinct storeys"]}],
                "conservation_status": "UNESCO World Heritage Site",
            },
            "deities": [], "saints": [], "historical_figures": [],
            "visiting_info": {
                "timings": {"daily": {"open": "07:00", "close": "17:00"}},
                "dress_code": {"general": []}, "guidelines": [], "accessibility": {"general": []},
            },
            "significance": {
                "religious": "", "architectural": "A masterpiece of Indo-Islamic Afghan architecture.",
                "cultural": "One of the most visited monuments in Delhi.",
                "historical": "", "archaeological": "", "educational": "",
                "special_features": ["Unique fluted design"],
            },
            "festivals": [], "common_queries": [],
        },
    },
    {
        "id": "hawa_mahal",
        "type": "palace",
        "type_group": "forts_palaces",
        "tradition": "",
        "state_id": "rajasthan",
        "data": {
            "name": "Hawa Mahal",
            "type": "palace",
            "type_group": "forts_palaces",
            "tradition": "",
            "location": {
                "latitude": 26.9239, "longitude": 75.8267, "elevation": 431,
                "address": "Badi Choupad, Jaipur, Rajasthan 302002",
                "directional_significance": {}, "nearby_landmarks": ["City Palace, Jaipur"],
            },
            "history": {
                "origin": "Built in 1799 by Maharaja Sawai Pratap Singh.",
                "key_events": [], "mythology": [],
            },
            "architecture": {
                "style": "Rajput architecture",
                "main_structures": [{"name": "Facade", "description": "Five-storey pyramidal facade with 953 small windows (jharokhas).", "significance": "Allowed royal women to observe street festivities unseen.", "features": ["Honeycomb structure"]}],
                "conservation_status": "Actively maintained",
            },
            "deities": [], "saints": [], "historical_figures": [],
            "visiting_info": {
                "timings": {"daily": {"open": "09:00", "close": "16:30"}},
                "dress_code": {"general": []}, "guidelines": [], "accessibility": {"general": []},
            },
            "significance": {
                "religious": "", "architectural": "Iconic example of Rajput architecture, built without foundations.",
                "cultural": "A symbol of Jaipur, the Pink City.",
                "historical": "", "archaeological": "", "educational": "",
                "special_features": ["953 windows for natural ventilation"],
            },
            "festivals": [], "common_queries": [],
        },
    },
    {
        "id": "ellora_caves",
        "type": "cave",
        "type_group": "monuments_heritage",
        "tradition": "",
        "state_id": "maharashtra",
        "data": {
            "name": "Ellora Caves",
            "type": "cave",
            "type_group": "monuments_heritage",
            "tradition": "",
            "location": {
                "latitude": 20.0258, "longitude": 75.1780, "elevation": 588,
                "address": "Aurangabad, Maharashtra 431102",
                "directional_significance": {}, "nearby_landmarks": ["Ajanta Caves"],
            },
            "history": {
                "origin": "Rock-cut cave complex built between the 6th and 10th centuries CE.",
                "key_events": [], "mythology": [],
            },
            "architecture": {
                "style": "Rock-cut architecture",
                "main_structures": [{"name": "Kailasa Temple", "description": "Monolithic rock-cut Hindu temple.", "significance": "Largest single monolithic rock excavation in the world.", "features": ["Carved from a single rock"]}],
                "conservation_status": "UNESCO World Heritage Site",
            },
            "deities": [], "saints": [], "historical_figures": [],
            "visiting_info": {
                "timings": {"daily": {"open": "09:00", "close": "17:00"}},
                "dress_code": {"general": []}, "guidelines": ["Closed on Tuesdays"], "accessibility": {"general": []},
            },
            "significance": {
                "religious": "Includes Buddhist, Hindu, and Jain monuments, reflecting religious harmony.",
                "architectural": "Exceptional example of rock-cut architecture.",
                "cultural": "Represents the artistic achievement of ancient India.",
                "historical": "", "archaeological": "", "educational": "",
                "special_features": ["34 caves spanning three religions"],
            },
            "festivals": [], "common_queries": [],
        },
    },
]


def main():
    if os.path.exists(OUTPUT_DB):
        os.remove(OUTPUT_DB)

    conn = sqlite3.connect(OUTPUT_DB)
    conn.executescript("""
        CREATE TABLE IF NOT EXISTS heritage_sites (
            id            TEXT NOT NULL,
            name          TEXT NOT NULL,
            type          TEXT NOT NULL,
            language_code TEXT NOT NULL,
            latitude      REAL,
            longitude     REAL,
            data          TEXT NOT NULL,
            tradition     TEXT,
            type_group    TEXT,
            PRIMARY KEY (id, language_code)
        );

        CREATE TABLE IF NOT EXISTS regions (
            id   TEXT PRIMARY KEY,
            name TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS states (
            id        TEXT PRIMARY KEY,
            name      TEXT NOT NULL,
            region_id TEXT NOT NULL,
            FOREIGN KEY (region_id) REFERENCES regions(id)
        );

        CREATE TABLE IF NOT EXISTS site_states (
            site_id  TEXT NOT NULL,
            state_id TEXT NOT NULL,
            PRIMARY KEY (site_id, state_id)
        );

        CREATE INDEX IF NOT EXISTS idx_sites_lang ON heritage_sites(language_code);
        CREATE INDEX IF NOT EXISTS idx_sites_type_lang ON heritage_sites(type, language_code);
        CREATE INDEX IF NOT EXISTS idx_sites_latlon ON heritage_sites(latitude, longitude);
        CREATE INDEX IF NOT EXISTS idx_sites_name_lang ON heritage_sites(name, language_code);
        CREATE INDEX IF NOT EXISTS idx_site_states_state ON site_states(state_id);
        CREATE INDEX IF NOT EXISTS idx_states_region ON states(region_id);
    """)

    for site in SITES:
        conn.execute(
            "INSERT INTO heritage_sites (id, name, type, language_code, latitude, longitude, data, tradition, type_group) "
            "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (
                site["id"],
                site["data"]["name"],
                site["type"],
                LANG,
                site["data"]["location"]["latitude"],
                site["data"]["location"]["longitude"],
                json.dumps(site["data"]),
                site["tradition"],
                site["type_group"],
            ),
        )
        conn.execute(
            "INSERT INTO site_states (site_id, state_id) VALUES (?, ?)",
            (site["id"], site["state_id"]),
        )

    conn.commit()
    conn.close()

    with open(OUTPUT_DB, "rb") as f_in, gzip.open(OUTPUT_GZ, "wb") as f_out:
        f_out.writelines(f_in)

    os.remove(OUTPUT_DB)
    print(f"Wrote {OUTPUT_GZ} ({len(SITES)} sample sites)")


if __name__ == "__main__":
    main()
