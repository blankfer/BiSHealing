-- WRITTEN BY dev/bosslearn.py - do not edit. What each boss does and when, learned from combat logs, not typed in.
-- first / every = seconds; clock = its pace holds by itself; school + many = the hits that set its clock again;
-- right / said = how often it was right on pulls it had not learned from. care = debuffs to know about (Debuffs.lua).
local _, NS = ...
NS = NS or {}
NS.BOSSBOOK = { pulls = 440, bosses = {
    [484] = { name = "Baron Rivendare", pulls = 2, care = { 15708 },
    },
    [2801] = { name = "Darkmaster Gandling", pulls = 4, care = { 7068 },
    },
    [2807] = { name = "Lord Alexei Barov", pulls = 4, care = { 17820 },
    },
    [3063] = { name = "Warchief Rend Blackhand", pulls = 1, care = { 15708 },
    },
    [3337] = { name = "Bandalar, Summit Guardian", pulls = 11,
        { id = 1250381, name = "Entangling Roots", who = "some", first = 48.9, every = 60.7, clock = true, right = 25, said = 25 },
        { id = 1250396, name = "Heaven's Wrath", who = "some", first = 57.6, every = 60.7, clock = true, right = 24, said = 24 },
    },
    [3338] = { name = "Old Gloomlurker", pulls = 4,
        { id = 1271867, name = "Writhing Agony", who = "all", first = 35.3, every = 43.6, clock = true, right = 16, said = 17 },
    },
    [3341] = { name = "Priestess of the Eclipse", pulls = 4, care = { 1271351, 1271352 },
    },
    [3342] = { name = "The Restoration of Ala'ro", pulls = 4, care = { 1289941 },
    },
    [3347] = { name = "Council of Thorns", pulls = 8,
        { id = 1289133, name = "Mass Insect Swarm", who = "some", first = 46.2, every = 46.1, clock = true, right = 21, said = 22 },
    },
    [3349] = { name = "The Wild King", pulls = 2, care = { 1269603 },
    },
    [3489] = { name = "Khalith the Dreadspinner", pulls = 9,
        { id = 1292328, name = "Ruinous Blight", who = "all", first = 20.7, every = 25.5, clock = true, right = 66, said = 66 },
    },
    [3490] = { name = "Sonya Darkhallow", pulls = 22,
        { id = 1292396, name = "Fan of Knives", who = "one", first = 21.5, right = 20, said = 22 },
    },
} }
