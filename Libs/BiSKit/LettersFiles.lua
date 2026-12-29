--[[
  BiSTheme / LettersFiles.lua  --  THE FONT FILES of Letters.lua (26 Dec 2026, Arn: "can we put them all in game and let the people choose", "i guess
  these fonts go in the library idk?"). The part "letters" of the kit: whoever carries it hands its files in, everybody of ours can wear them. Small plain
  copies made by dev/fontcopy.py; whose they are: BiSLetters-LICENSE.txt. A new file is seen only after the whole game was started anew.
]]
local addon = ...
local T = BiSTheme
if not (T and T.Letters) or type(addon) ~= "string" then return end
local MINOR = 1
if (T.LETTERSFILES_MINOR or 0) >= MINOR then return end
T.LETTERSFILES_MINOR = MINOR
local at = "Interface\\AddOns\\" .. addon .. (addon == "BiSTheme" and "\\" or "\\Libs\\BiSKit\\")
for key, file in pairs({ atkinson = "BiSLettersA.ttf", slim = "BiSLettersC.ttf", inter = "BiSLettersI.ttf" }) do T.Letters.Add({ key = key, file = at .. file }) end
