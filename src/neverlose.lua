-- Neverlose CS2-style UI library. This module only creates interface elements.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Library = { Version = "4.2.0", Flags = {} }
-- Port of the unit-scale geometry in menu_core.h and players_ui.h. Roblox
-- UIScale scales this coordinate system as a whole. Font metrics are from
-- the supplied NotoSans-Regular.ttf at 13px/10px (FreeType: 18px/14px).
local reference = {
    width = 800, height = 613, sidebar = 170, header = 55,
    fontHeight = 18, headingHeight = 14, padding = 14,
    groupTop = 15, groupGap = 15, columnGap = 16, rowGap = 15, navRow = 32,
}
reference.rowHeight = reference.fontHeight + 6
reference.groupWidth = math.min(300, ((reference.width - reference.sidebar - 30) - reference.columnGap) / 2)
reference.innerWidth = reference.groupWidth - 2 * reference.padding
reference.selectWidth = math.min(math.floor(reference.innerWidth / 2.2 + 1e-6) + 12, reference.innerWidth * 0.5)
-- NativePreviewLayout and PreviewBoundingBox in players_ui.h, at scale 1.
local bodyX, bodyY = reference.sidebar + 1, reference.header + 1
local bodyW, bodyH = reference.width - reference.sidebar - 2, reference.height - bodyY - 1
local workX, workW = bodyX + 10, bodyW - 20
local offsetMax = math.max(11, workX + workW - bodyX)
local columnX = math.floor(bodyX + 10 + (offsetMax - 10) * 0.5 + 5)
local toolbarY = bodyY + 10
local childY = toolbarY + reference.rowHeight + 5
local childW = math.floor(math.max(4, bodyX + offsetMax - 5 - columnX))
local childH = math.floor(math.max(4, bodyY + bodyH - 10 - childY))
reference.preview = {
    x = columnX, toolbarY = toolbarY,
    childY = childY, childWidth = childW, childHeight = childH,
    boxX = columnX + 60, boxY = childY + 60 - 25,
    boxWidth = childW - 120, boxHeight = childH - 120,
}
function reference.cardHeight(count)
    if count <= 0 then return 14 end
    return 14 + count * reference.rowHeight + (count - 1) * reference.rowGap
end
-- Internal diagnostics allow tests to assert the same geometry as the port.
Library._reference = reference
-- Dark palette and metrics adapted from the supplied menu reference.
local theme = {
    background = Color3.fromRGB(5, 8, 15),
    sidebar = Color3.fromRGB(5, 8, 15),
    panel = Color3.fromRGB(18, 18, 26),
    control = Color3.fromRGB(33, 33, 50),
    border = Color3.fromRGB(40, 42, 52),
    separator = Color3.fromRGB(36, 38, 46),
    accent = Color3.fromRGB(79, 125, 255),
    text = Color3.fromRGB(214, 214, 219),
    muted = Color3.fromRGB(164, 164, 169),
    dim = Color3.fromRGB(102, 104, 113),
}
-- The reference renders its bundled Noto Sans faces with FreeType hinting.
-- Roblox's text rasterizer is different: its Regular face looks too thin at
-- these small sizes. Use Medium for body text and SemiBold for navigation as
-- a visual approximation, without increasing the text sizes.
local function makeFont(weight)
    return Font.new("rbxassetid://12187370747", weight, Enum.FontStyle.Normal)
end
local mediumFont = makeFont(Enum.FontWeight.Medium)
local semiboldFont = makeFont(Enum.FontWeight.SemiBold)
local espLabelFont = Font.new("rbxassetid://12187371840", Enum.FontWeight.Bold, Enum.FontStyle.Normal) -- Silkscreen: crisp SmallFonts-style ESP labels
-- Roblox TextSize and FreeType's em size use different metrics. A modest
-- adjustment makes the 13px reference text closer in width without restoring
-- the earlier, oversized 17-19px labels.
local function fontPixels(emSize)
    return math.floor(emSize * 1.15 + 0.5)
end

-- FreeType NotoSans-Regular advances, 13px, from the supplied source font.
-- Used for the reference dropdown width (the GUI text is still rendered by Roblox).
local regularAdvances13 = { 3,4,5,8,7,11,10,3,4,4,7,7,3,4,3,5,7,7,7,7,7,7,7,7,7,7,3,3,7,7,7,6,12,8,8,8,9,7,7,9,10,4,4,8,7,12,10,10,8,10,8,7,7,10,8,12,8,7,7,4,5,4,7,6,8,7,8,6,8,7,4,8,8,3,3,7,3,12,8,8,8,8,5,6,5,8,7,10,7,7,6,5,7,5,7 }
local mediumAdvances13 = { 3,4,6,8,7,11,10,3,4,4,7,7,4,4,4,5,7,7,7,7,7,7,7,7,7,7,4,4,7,7,7,6,12,9,9,8,10,7,7,9,10,5,4,8,7,12,10,10,8,10,8,7,7,10,8,12,8,8,7,4,5,4,7,6,4,7,8,6,8,7,5,8,8,4,4,7,4,12,8,8,8,8,6,6,5,8,7,10,7,7,6,5,7,5,7 }
local function referenceTextWidth(text, advances)
    advances = advances or regularAdvances13
    local width = 0
    local ok = pcall(function()
        for _, cp in utf8.codes(tostring(text)) do
            width = width + (advances[cp - 31] or 7)
        end
    end)
    return ok and width or #tostring(text) * 7
end

local childOrder = setmetatable({}, { __mode = "k" })
local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties or {}) do object[key] = value end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        object.FontFace = mediumFont
    end
    if parent and object:IsA("GuiObject") and (not properties or properties.LayoutOrder == nil) then
        childOrder[parent] = (childOrder[parent] or 0) + 1
        object.LayoutOrder = childOrder[parent]
    end
    object.Parent = parent
    return object
end
local function corner(object, radius)
    local existing = object:FindFirstChildOfClass("UICorner")
    if existing then existing.CornerRadius = UDim.new(0, radius or 4); return existing end
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 4) }, object)
end
local function stroke(object, color)
    return create("UIStroke", { Color = color or theme.border, Thickness = 1 }, object)
end
local function padding(object, top, right, bottom, left)
    create("UIPadding", { PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom), PaddingLeft = UDim.new(0, left) }, object)
end
local function list(object, gap)
    return create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 0) }, object)
end
local function label(parent, text, size, color)
    return create("TextLabel", { BackgroundTransparency = 1, Size = size, Text = tostring(text or ""),
        TextColor3 = color or theme.text, TextSize = fontPixels(13),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, text, size, color)
    local object = create("TextButton", { AutoButtonColor = false, BackgroundColor3 = color or theme.control,
        BorderSizePixel = 0, Size = size, Text = text or "", TextColor3 = theme.text,
        TextSize = 15 }, parent)
    corner(object, 4)
    return object
end
-- Rasterised from the icon font supplied in OverlayMenu.  Values are FreeType
-- coverage bytes at 13px (the source menu's default); no external asset IDs or
-- executor file APIs are needed for these built-in icons.
local referenceGlyphs = {
    ["crosshair"] = {13, 14, 0, 13,
        "00000000000344030000000000",
        "000000000266ff660200000000",
        "00000064e8ffffffe761000000",
        "00008bffd7a5ffa5d8ff870000",
        "0046ffb30814961309b7fe4100",
        "00aef612000000000015f8a800",
        "7ff7ee8900139412008aeff57e",
        "befefbca0226d62502cbfbfebd",
        "00c2e804000000000005ebbd00",
        "0069ff7e000654050082ff6400",
        "0002c0ff9b6fff6f9dffbc0200",
        "00000fa9ffffffffffa50e0000",
        "000000002f9eff9d2e00000000",
        "000000000010860f0000000000",
    },
    ["mouse"] = {10, 14, 0, 10,
        "00000e412c4234050000",
        "0061f2ff77b7ffd93600",
        "46ffffff77b7ffffeb16",
        "c2ffffff77b7ffffff80",
        "f3ffffff77b7ffffffb3",
        "7f7f7f7f3b5b7f7f7f5f",
        "afafafafafafafafaf83",
        "ffffffffffffffffffbf",
        "ffffffffffffffffffbf",
        "fbffffffffffffffffba",
        "d0ffffffffffffffff8e",
        "71fffffffffffffffb33",
        "02a2fffffffffff96900",
        "000042839f9d76280000",
    },
    ["image"] = {13, 12, 0, 13,
        "1a7b9090909090909090907a19",
        "c5ffffffffffffffffffffffc3",
        "ffe32e5effffffffffffffffff",
        "ffb3000afdffffffffffffffff",
        "fffe9dc3ffffffaeecffffffff",
        "ffffffffffffb6004bffffffff",
        "fffffffdffee1a00009cffffff",
        "fffff22e6e590000000de0ffff",
        "fffe510000000000000041feff",
        "ffbf000000000000000000c1ff",
        "ddffd4d0d0d0d0d0d0d0d4ffdc",
        "42bbd0d0d0d0d0d0d0d0d0bb41",
    },
    ["layers"] = {14, 14, 0, 15,
        "000000000000234c090000000000",
        "0000000037adfdffeb7f13000000",
        "00014ac1fffffffffffff5922000",
        "0bd0fffffffffffffffffffffc7d",
        "0295f7ffffffffffffffffffdd4e",
        "00001886efffffffffffcd570400",
        "0290ed973072e2ffba454fc5d94b",
        "0cd3fffffdab432f64d7fffffd7f",
        "00014fc5fffffffffffff7972300",
        "0051ae573fb2feffed842d859a22",
        "0ef6ffffdd6b30513199f8ffffa3",
        "001d8ff3fffff6deffffffd56106",
        "000000117ce9ffffffc44e010000",
        "0000000000086591390000000000",
    },
    ["sliders-horizontal"] = {12, 12, 0, 11,
        "1a7b8f8f8f8f8f8f8f8c3e00",
        "c4fffffffffffffffffffe24",
        "ffffff7d60ffffffffffff5f",
        "ffe152110847474748a7ff5f",
        "ffd02105021717171883ff5f",
        "ffffff5b3cffffffffffff5f",
        "fffffffcf9ffbc42f9ffff5f",
        "ffe6625757572b004db2ff5f",
        "ffcb1107070703000778ff5f",
        "ffffffffffff9406efffff5f",
        "ddfffffffffffeebffffff3c",
        "42bbcfcfcfcfcfcfcfcc7e00",
    },
    ["user"] = {12, 14, 0, 11,
        "00000000114c270000000000",
        "00000064fcffffb507000000",
        "000030feffffffff8a000000",
        "000078ffffffffffd3000000",
        "000068ffffffffffc3000000",
        "00001defffffffff68000000",
        "00000035cffee77700000000",
        "00000000000e000000000000",
        "00002472a1a7a78447000000",
        "006af7ffffffffffffb10d00",
        "3efeffffffffffffffff9900",
        "b9ffffffffffffffffffff17",
        "ebffffffffffffffffffff4a",
        "779f9f9f9f9f9f9f9f9f9819",
    },
    ["globe"] = {13, 14, 0, 13,
        "000000000e3c553b0d00000000",
        "00000f97f4fff5fcf4970f0000",
        "0021dbffffe221394fdbdb2000",
        "07ceffcb6fe5bb4b000cb7cc06",
        "64ffffa1ddbb0c00003b31ee61",
        "c2fffffff61402006a95318bc1",
        "ebfffffffb66d789ffa70a58ea",
        "f3ffffffffd48ec2ffdc0048f2",
        "d0ffffff980300005dd5a197cf",
        "80ffffff2000000000006cfd7d",
        "17ecffff630000000001a2eb16",
        "0048f9fff2824100109bf94600",
        "000036dafffff4b7f2d9360000",
        "0000000147819a814601000000",
    },
    ["puzzle"] = {13, 14, 0, 13,
        "00000000000000075d60604a03",
        "0000000000000047ffffffffac",
        "37abc0c0bd22001cb2fcfffffc",
        "d7ffffffff64000000c3ffffff",
        "ffffffffffff5d20c1feffffff",
        "fffffaffffaa182ee6feffedd3",
        "ffff2879ff4800000092dd0400",
        "7276011a851300000001080000",
        "92a8a8a8a51b83630059a72900",
        "fffffffff932e8dc22d0ff6000",
        "ffffffcd0800e8ffffffff6000",
        "ffffffee7109e8ffffffff6000",
        "cbffffffff48e8ffffffff2a00",
        "248ba0a09e1a7ba0a09c4e0000",
    },
    ["chevron-right"] = {7, 11, 1, 8,
        "21a21f00000000",
        "2ffadf1f000000",
        "004efadf1f0000",
        "00004efadf1f00",
        "0000004efadf11",
        "00000023e7f825",
        "000023e3f84b00",
        "0022e2f84b0000",
        "17e2f84b000000",
        "38e74a00000000",
        "00000000000000",
    },
    ["chevron-down"] = {11, 7, 0, 11,
        "0008000000000000000800",
        "16f88d00000000003ff26b",
        "01b1ff900000003ff4e925",
        "0006b2ff91003ff4e92a00",
        "000006b2ffabf4e92a0000",
        "00000006b2ffe92a000000",
        "0000000006732600000000",
    },
    ["x"] = {10, 10, 0, 10,
        "00000000000000000000",
        "11d15f0000000294aa00",
        "06d2fe630002a1ff9400",
        "0015d3fe67a1ffa10200",
        "000015d3ffffa1020000",
        "000002a8ffff67000000",
        "0002a3ffa8d3fe630000",
        "00a1ffa30215d3fe5f00",
        "17fea102000015d2d100",
        "00170000000000061100",
    },
    ["search"] = {14, 14, 0, 13,
        "0000000837502000000000000000",
        "000377f8ffffffd0300000000000",
        "00a9ffc8765495f0fa3d00000000",
        "57ffab0400000035efdc09000000",
        "b8f608000000000073ff46000000",
        "eaba0000000000002fff7a000000",
        "e2c60000000000003bff77000000",
        "aefc15000000000086ff45000000",
        "3cfdcd1100000057fcd001000000",
        "0081ffe9a484c3fcffe121000000",
        "00004ad1fdfff9a265fae0200000",
        "000000000b230400004efae02000",
        "000000000000000000004efad300",
        "0000000000000000000000436e00",
    },
    ["save"] = {13, 13, 0, 12,
        "06505f5f5f5f5f5f550e000000",
        "b2ffffffffffffffffdc1d0000",
        "fcf9755f5f5f5f60beffdd1d00",
        "ffc300000000000043ffffd908",
        "ffbf0000000000003fffffff39",
        "ffec341f1f1f1f2091ffffff3f",
        "ffffffffffffffffffffffff3f",
        "ffffffffffcfbbfdffffffff3f",
        "ffffffffb1010077ffffffff3f",
        "ffffffff6f000034ffffffff3f",
        "ffffffffd01305a2ffffffff3f",
        "eafffffffffbf4ffffffffff29",
        "4dd1dfdfdfdfdfdfdfdfd97b00",
    },
    ["settings"] = {12, 12, 0, 11,
        "1a7b909090909090908c3e00",
        "c5fffffffffffffffffffe24",
        "fffff6ffffffffffffffff5f",
        "ffc005de7314141414a0ff60",
        "fff19afbdeb4b4b4b4ecff60",
        "ffe46bf4c084848484d7ff60",
        "ffcd2ae59244444444b5ff60",
        "fffedbfffdf4f4f4f4ffff60",
        "ffba00db630000000094ff60",
        "fff8bafef1d4d4d4d4f9ff60",
        "ddffffffffffffffffffff3c",
        "42bbd0d0d0d0d0d0d0cc7e00",
    },
    ["preview-teammate"] = {17, 14, 0, 16,
        "00000000104b2700000000000000000000",
        "00000061fcffffb5070000000000000000",
        "00002efeffffffff8a0000000000000000",
        "000075ffffffffffd40000000000000000",
        "000066ffffffffffc40000000000000000",
        "00001cefffffffff690000184c4c4c4402",
        "00000035d2ffea7a00000072ececece520",
        "0000000000100100000000000000000000",
        "00002472a1a8a785470000000000000000",
        "006af7ffffffffffffb10d000000000000",
        "3efeffffffffffffffff9a000000000000",
        "b9ffffffffffffffffffff170000000000",
        "ecffffffffffffffffffff4b0000000000",
        "77a0a0a0a0a0a0a0a0a098190000000000",
    },
    ["preview-universal"] = {13, 14, 0, 13,
        "00000000000000002c5f5f5f37",
        "0000000000000000c5fffffff5",
        "00000000000000001763f9ffff",
        "000000000000000023e3f9d8ff",
        "0000000000000021e2f94c9afa",
        "0000000000000097f94b002651",
        "00000000000000142700000000",
        "00000000020000000000000000",
        "1d080022db8300000000000000",
        "ef8e22e1f84300000000000000",
        "ffbfe1f84b0000000000000000",
        "fffff94b000000000000000000",
        "feffffffab0000000000000000",
        "719f9f9f5c0000000000000000",
    },
    ["check"] = {13, 10, -1, 11,
        "00000000000000000000000000",
        "000000000000000000003fd22f",
        "0000000000000000003ff4e91b",
        "00000000000000003ff4e92a00",
        "007c4a000000003ff4e92a0000",
        "00d2fb5500003ff4e92a000000",
        "001cdcfb563ff4e92a00000000",
        "00001cdcfcf5e92a0000000000",
        "0000001cdbe92a000000000000",
        "00000000090e00000000000000",
    },
    ["presets"] = {17, 12, 0, 16,
        "00000000105a8466100000000000000000",
        "0000003ae4ffffffe52500000000000000",
        "000010e4ffffffffffe4aadf980a000000",
        "00005cffffffffffffffffffff88000000",
        "00009bffffffffffffffffffffc2000000",
        "0abaffffffffffffffffffffffd9400000",
        "8effffffffffffffffffffffffffff6c00",
        "e5fffffffffffffffffffffffffffff50e",
        "edffffffffffffffffffffffffffffff33",
        "b1fffffffffffffffffffffffffffffd10",
        "24eeffffffffffffffffffffffffff8700",
        "001a92c5cfcfcfcfcfcfcfcfcfb6610000",
    },
    ["automatic"] = {12, 14, 0, 11,
        "0000000001400f0000000000",
        "0000000196ffd91900000000",
        "00000196ffffffd919000000",
        "000196ffffffffffd9190000",
        "0043ffffffffffffffa20000",
        "000c7480f8ffffa87f2f0000",
        "00000000f0ffff5000000000",
        "00000000f0ffff5000000000",
        "1d080000ecffff4c00002401",
        "ef8e00005990830b002fff4e",
        "ffa00000000000000040ff60",
        "efc60900000000000071ff4e",
        "90ffffffffffffffffffe10d",
        "02639ba0a0a0a0a09f821800",
    },
    ["trash"] = {15, 14, 0, 15,
        "000000105e5f5f3000000000000000",
        "618f8fd7fffffffc938f8511000000",
        "d7fffffffffffffffffffb3b000000",
        "0a2f2f2f2f2f2f2f2f2f1b00000000",
        "26ffffffffffffffffff8400000000",
        "16ffffffffffffffffd44800000000",
        "06fffffffffffff254468d88400000",
        "00f6ffffffffff538cffffffff7b00",
        "00e7ffffffffcc49ffff9eafffff37",
        "00d7ffffffff968fffff9059d2ff7f",
        "00c7ffffffff8f8cffffea9fdcff7a",
        "00b7ffffffffcc44ffffffffffff33",
        "0099ffffffffff6580ffffffff7000",
        "001d909f9f9f9f9c163b827d350000",
    },
    ["plus"] = {11, 12, 0, 11,
        "00000000000e0000000000",
        "000000000ff76600000000",
        "000000001fff7f00000000",
        "000000001fff7f00000000",
        "000000001fff7f00000000",
        "3aadafafb9ffd7afafaf78",
        "5fedefeff1fff7efefefb6",
        "000000001fff7f00000000",
        "000000001fff7f00000000",
        "000000001fff7f00000000",
        "0000000017ff7700000000",
        "0000000000471000000000",
    },
    ["sort"] = {15, 12, 0, 15,
        "00002666000000358e3d0000000000",
        "00008cff0d000087ff960000000000",
        "000090ff100000000f000000000000",
        "000090ff100000134f504503000000",
        "000090ff10000096ffffff44000000",
        "000090ff100000144f504503000000",
        "000090ff100000000f101010040000",
        "111390ff10240087ffffffffd50000",
        "b3e8b3ff9eff2e368f909090610000",
        "45f9ffffffb3030000000000000000",
        "0058fdffc409005ecfd0d0d0d0ce51",
        "00005fab1000005fcfd0d0d0d0ce52",
    },
    ["more"] = {12, 4, 0, 11,
        "03370c0001360f0000361400",
        "90ffce0080ffdc0271ffe507",
        "afffec019ffff50891fffb11",
        "197c3200137b3a000e774100",
    },
    ["load"] = {12, 9, 0, 11,
        "00000018400d000000000000",
        "000066f9fffa581305000000",
        "0018f9fffffffcfce6240000",
        "005effffff51f8ffff7b0000",
        "5dfbffffff34f4ffffd73e00",
        "d5fffff02f2042befffff614",
        "e8ffffffba0887ffffffff31",
        "78fffffffff8ffffffffd405",
        "004a89909090909090751100",
    },
}
local referenceLogo = {
    "000000005abcff24ffffffffffffffffffffffffffffff34000000000000000044aaff14fdfeffebfffffffffffffffeffffff300098ff02d6efff66ffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "034f855e0e9dfefbffffffffffffffffffffffffffffffeaffffff0703528a51078eedcaeaf6fffffffffffffffffffed6dfe938025fa06d56bbfffeffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcffffffffffffffffffffffffffffffffffffffff9703528ad80582d8ffeaf6fffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcfffffffffffffffffffffffffffffffffffffffffc3d7aa5f70582d8ffeaf6fffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcfffffffffffffffffffffffffffffffffffffffffff6f9fbff0582d9ffeaf6fffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcfffffffffffffffffffefffffffdfeffffffffffffffffffffb1e0ffffe9f6fffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcffffffffffffffffffffffffff77c8fffffffffffffffffffffefefffff8fcfffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcfffffffffffffffffffffffeff0497fdffcdebfffffffffffffffffffffffffffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffff0000000000000000000000000000000000000000",
    "035188ff0d9dfcffffffffffffffffffffffffff0067afff1ea4fffff8fcfffffffffffffffffffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffffffffff11ffffff11ffffff11ffffff11ffffff11",
    "035188ff0d9dfcfffffffffffffffffffffffffe005089fe0083dcff6ac3fffffffffffffffffffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff",
    "035188ff0d9dfcffffffffffffffffffffffffff014f8888025792ff0094f8ffc6e9fffffffffffffffffffffffffffe9fbad147025893ff57bcfeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff",
    "035188ff0b9dfcffd4eeffffd2edfffffbfdffd703528a0503528adc0264a8ff0b9cffffd2edffffd2edffffe9f7ffe794b3cc40025893ff49b6feffd3edffffd2edffffd2edffffd2edffffd2edffffd2edffffe2f3ffeeffffffd2",
    "035289ff0172c0ff0172c0fe008def8a0097ff090000000003528a2d035189fa026db8ff0171c0ff0087e4980096ff3403528a1c03548eff0172c0ff0171c0ff0171c0ff0171c0ff0171c0ff0171c0ff017bd0c40097ff4700000000",
}

local function referenceIcon(object, glyph)
    local width, height, left, advance = glyph[1], glyph[2], glyph[3], glyph[4]
    -- Pixel runs must share one rounded origin; fractional per-run placement
    -- blurs or distorts these small bitmap icons in Roblox's rasterizer.
    local originX = math.floor((object.Size.X.Offset - advance) / 2 + 0.5) + left
    local originY = math.floor((object.Size.Y.Offset - height) / 2 + 0.5)
    local pixels = {}
    for y = 0, height - 1 do
        local row = glyph[5 + y]
        local x = 0
        while x < width do
            local alpha = tonumber(row:sub(x * 2 + 1, x * 2 + 2), 16)
            local first = x
            x = x + 1
            while x < width and tonumber(row:sub(x * 2 + 1, x * 2 + 2), 16) == alpha do x = x + 1 end
            -- Fonts::Text clips each glyph to its advance-width box.
            local from = math.max(first, -left)
            local to = math.min(x, advance - left)
            if alpha > 0 and to > from then
                local pixel = create("Frame", { Name = "ReferenceGlyphPixel", BorderSizePixel = 0,
                    Position = UDim2.fromOffset(originX + from, originY + y),
                    Size = UDim2.fromOffset(to - from, 1), BackgroundColor3 = object.ImageColor3,
                    BackgroundTransparency = 1 - alpha / 255 }, object)
                table.insert(pixels, { pixel, alpha / 255 })
            end
        end
    end
    local function update()
        local opacity = 1 - (object.ImageTransparency or 0)
        for _, entry in ipairs(pixels) do
            entry[1].BackgroundColor3 = object.ImageColor3
            entry[1].BackgroundTransparency = 1 - entry[2] * opacity
        end
    end
    object:GetPropertyChangedSignal("ImageColor3"):Connect(update)
    object:GetPropertyChangedSignal("ImageTransparency"):Connect(update)
    update()
end
local function renderReferenceLogo(parent)
    local logo = create("Frame", { Name = "ReferenceLogo", Position = UDim2.fromOffset(6, 11),
        Size = UDim2.fromOffset(23, 13), BackgroundTransparency = 1, BorderSizePixel = 0 }, parent)
    for y, row in ipairs(referenceLogo) do
        local x = 0
        while x < 23 do
            local rgba = row:sub(x * 8 + 1, x * 8 + 8)
            local first = x
            x = x + 1
            while x < 23 and row:sub(x * 8 + 1, x * 8 + 8) == rgba do x = x + 1 end
            local alpha = tonumber(rgba:sub(7, 8), 16)
            if alpha > 0 then
                create("Frame", { Name = "ReferenceLogoPixel", BorderSizePixel = 0,
                    Position = UDim2.fromOffset(first, y - 1), Size = UDim2.fromOffset(x - first, 1),
                    BackgroundColor3 = Color3.fromRGB(tonumber(rgba:sub(1, 2), 16), tonumber(rgba:sub(3, 4), 16), tonumber(rgba:sub(5, 6), 16)),
                    BackgroundTransparency = 1 - alpha / 255 }, logo)
            end
        end
    end
end

-- 48px Lucide sprites (latte-soft/lucide-roblox, MIT; Lucide, ISC).
-- Only the atlas coordinates used by this library are included.
local icons = {
    crosshair = {16898613044, 453, 869}, mouse = {16898613613, 563, 918},
    image = {16898613509, 306, 918}, layers = {16898613509, 98, 967},
    ["sliders-horizontal"] = {16898613777, 820, 355}, puzzle = {16898613699, 49, 918},
    ["chevron-down"] = {16898612819, 196, 918}, ["chevron-right"] = {16898612819, 869, 759},
    search = {16898613699, 918, 857}, x = {16898613869, 869, 906},
    save = {16898613699, 918, 453}, ["circle-dot"] = {16898613044, 514, 771},
    user = {16898613869, 661, 869}, settings = {16898613777, 771, 257},
    globe = {16898613509, 771, 563}, palette = {16898613613, 453, 918},
}
local defaultTabIcons = { rage = "crosshair", legit = "mouse", visuals = "image", inventory = "layers",
    miscellaneous = "sliders-horizontal", settings = "settings", extensions = "puzzle" }
local function icon(parent, name, size, color)
    local glyph, data = referenceGlyphs[name], icons[name]
    local image = ""
    if glyph then data = nil
    elseif data then image = "rbxassetid://" .. data[1]
    elseif type(name) == "number" then image = "rbxassetid://" .. name
    elseif type(name) == "string" and (name:match("^rbxassetid://%d+$") or name:match("^rbxthumb://")) then image = name
    else data = icons["circle-dot"]; image = "rbxassetid://" .. data[1] end
    local object = create("ImageLabel", { BackgroundTransparency = 1, Size = size, Image = image,
        ImageColor3 = color or theme.muted, ScaleType = Enum.ScaleType.Fit }, parent)
    if glyph then referenceIcon(object, glyph)
    elseif data then object.ImageRectSize = Vector2.new(48, 48); object.ImageRectOffset = Vector2.new(data[2], data[3]) end
    return object
end
local function callback(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[Neverlose UI] callback: " .. tostring(err)) end
end
local function parentGui(gui)
    if type(gethui) == "function" then
        local ok, parent = pcall(gethui)
        if ok and parent and pcall(function() gui.Parent = parent end) then return end
    end
    if pcall(function() gui.Parent = game:GetService("CoreGui") end) then return end
    local player = Players.LocalPlayer
    assert(player, "Neverlose UI needs a LocalPlayer or access to CoreGui")
    gui.Parent = player:WaitForChild("PlayerGui")
end
local function bind(window, signal, fn)
    local connection = signal:Connect(fn)
    table.insert(window._connections, connection)
    return connection
end
local function inputName(key)
    if typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown then return key.Name end
    return "None"
end
local function setFlag(window, flag, value)
    if flag then window.Flags[flag] = value; Library.Flags[flag] = value end
end

function Library:CreateWindow(options)
    options = options or {}
    local window = { Flags = {}, _connections = {}, _tabs = {}, _sections = {}, _destroyed = false,
        _configFields = {}, _configOrder = {}, _presets = {}, _presetMeta = {}, _presetSort = 1,
        _presetStamp = 0, _activePreset = options.Profile or "Default", _bindings = {} }
    -- C++ keybinds override a setting without replacing the stored value.
    -- Later bindings win when several bindings target the same setting.
    local function copyValue(value)
        if typeof(value) ~= "table" then return value end
        local copy = {}; for i, v in ipairs(value) do copy[i] = v end; return copy
    end
    local function effectiveValue(flag, base)
        for i = #window._bindings, 1, -1 do
            local binding = window._bindings[i]
            local field = window._configFields[flag]
            if binding._active and binding.Target == flag and field and field.validate(binding._value) then return binding._value end
        end
        return base
    end
    local function publishValue(flag, base, fn, silent)
        local value = base
        if flag then value = effectiveValue(flag, base) end
        if flag then setFlag(window, flag, copyValue(value)); Library.Flags[flag] = copyValue(value) end
        if not silent then callback(fn, copyValue(value)) end
    end
    local function notifyTarget(flag, silent)
        local field = window._configFields[flag]
        if field and field.notify then field.notify(silent) end
    end
    function window:GetEffective(flag)
        local field = self._configFields[flag]
        if not field then return nil end
        return copyValue(effectiveValue(flag, field.get()))
    end
    function window:GetBindings(flag)
        local result = {}
        for _, binding in ipairs(self._bindings) do
            if not flag or binding.Target == flag then table.insert(result, binding) end
        end
        return result
    end
    function window:CreateBinding(opts)
        opts = opts or {}
        assert(not self._destroyed, "Window is destroyed")
        assert(#self._bindings < 128, "Keybind limit: 128")
        local field = self._configFields[opts.Target]
        assert(field and field.notify, "Unknown or non-bindable target flag")
        local key = opts.Key or Enum.KeyCode.Unknown
        assert(typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode, "Invalid binding key")
        local mode = opts.Mode or "Toggle"
        assert(mode == "Toggle" or mode == "Hold", "Invalid binding mode")
        local value = opts.Value
        if value == nil and opts.ValueIsNil ~= true then value = field.get() end
        assert(field.validate(value), "Invalid binding value")
        local binding = { Target = opts.Target, _key = key, _mode = mode, _value = copyValue(value),
            _active = false, _down = false, _destroyed = false }
        table.insert(self._bindings, binding)
        function binding:IsActive() return self._active end
        function binding:GetKey() return self._key end
        function binding:GetMode() return self._mode end
        function binding:GetValue() return copyValue(self._value) end
        function binding:_activate(active, silent)
            active = not not active
            if self._destroyed or self._active == active then return end
            self._active = active
            notifyTarget(self.Target, silent)
        end
        function binding:SetKey(nextKey, silent)
            if self._destroyed or typeof(nextKey) ~= "EnumItem" or nextKey.EnumType ~= Enum.KeyCode then return false end
            if nextKey ~= self._key then self:_activate(false, silent); self._key = nextKey; self._down = false end
            return true
        end
        function binding:SetMode(nextMode, silent)
            if self._destroyed or (nextMode ~= "Toggle" and nextMode ~= "Hold") then return false end
            if nextMode ~= self._mode then self:_activate(false, silent); self._mode = nextMode; self._down = false end
            return true
        end
        function binding:SetValue(nextValue, silent)
            if self._destroyed or not field.validate(nextValue) then return false end
            self._value = copyValue(nextValue)
            if self._active then notifyTarget(self.Target, silent) end
            return true
        end
        function binding:Destroy(silent)
            if self._destroyed then return end
            self:_activate(false, silent); self._destroyed = true
            for i, entry in ipairs(window._bindings) do
                if entry == self then table.remove(window._bindings, i); break end
            end
        end
        return binding
    end
    local function resetBindings(silent)
        for _, binding in ipairs(window:GetBindings()) do
            binding._down = false
            binding:_activate(false, silent)
        end
    end
    -- Configs contain only explicitly registered control flags, never arbitrary
    -- executor state. Validation happens before applying any value.
    local function registerConfigField(flag, get, set, validate, notify)
        if not flag then return end
        assert(type(flag) == "string" and flag ~= "", "Flag must be a non-empty string")
        if not window._configFields[flag] then table.insert(window._configOrder, flag) end
        window._configFields[flag] = { get = get, set = set, validate = validate, notify = notify }
    end
    local function encodeConfigValue(value)
        local kind = typeof(value)
        if value == nil then return { type = "nil" } end
        if kind == "boolean" or kind == "string" then return { type = kind, value = value } end
        if kind == "number" then
            assert(value == value and value ~= math.huge and value ~= -math.huge, "Non-finite config value")
            return { type = kind, value = value }
        end
        if kind == "Color3" then return { type = "Color3", r = value.R, g = value.G, b = value.B } end
        if kind == "EnumItem" and value.EnumType == Enum.KeyCode then return { type = "KeyCode", value = value.Name } end
        if kind == "table" then
            local result = { type = "array", value = {} }
            for i, element in ipairs(value) do result.value[i] = encodeConfigValue(element) end
            return result
        end
        error("Unsupported config value: " .. tostring(kind))
    end
    local function decodeConfigValue(data, depth)
        assert(type(data) == "table" and type(data.type) == "string", "Invalid config value")
        assert(depth <= 2, "Config nesting is too deep")
        local kind, value = data.type, data.value
        if kind == "nil" then return nil end
        if kind == "boolean" or kind == "string" then assert(type(value) == kind, "Invalid " .. kind); return value end
        if kind == "number" then
            assert(type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge, "Invalid number")
            return value
        end
        if kind == "Color3" then
            for _, channel in ipairs({ data.r, data.g, data.b }) do
                assert(type(channel) == "number" and channel == channel and channel >= 0 and channel <= 1, "Invalid color")
            end
            assert(data.r ~= nil and data.g ~= nil and data.b ~= nil, "Missing color channel")
            return Color3.new(data.r, data.g, data.b)
        end
        if kind == "KeyCode" then
            assert(type(value) == "string" and #value <= 80, "Invalid key code")
            local ok, key = pcall(function() return Enum.KeyCode[value] end)
            assert(ok and key and typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode, "Unknown key code")
            return key
        end
        if kind == "array" then
            assert(type(value) == "table" and #value <= 1024, "Invalid array")
            local result, count = {}, 0
            for index in pairs(value) do
                assert(type(index) == "number" and index >= 1 and index % 1 == 0 and index <= #value, "Invalid array index")
                count = count + 1
            end
            assert(count == #value, "Sparse array")
            for i, element in ipairs(value) do
                result[i] = decodeConfigValue(element, depth + 1)
                assert(result[i] ~= nil and typeof(result[i]) ~= "table", "Invalid array item")
            end
            return result
        end
        error("Unknown config type: " .. kind)
    end
    function window:ExportConfig()
        local values = {}
        for _, flag in ipairs(self._configOrder) do
            values[flag] = encodeConfigValue(self._configFields[flag].get())
        end
        local bindings = {}
        for _, binding in ipairs(self._bindings) do
            table.insert(bindings, { target = binding.Target, key = encodeConfigValue(binding._key),
                mode = binding._mode, value = encodeConfigValue(binding._value) })
        end
        return { version = 1, values = values, bindings = bindings }
    end
    function window:ImportConfig(data, silent)
        if self._destroyed then return false, "Window is destroyed" end
        local pending, bindingRecords = {}, nil
        local ok, err = pcall(function()
            assert(type(data) == "table" and data.version == 1 and type(data.values) == "table", "Invalid config format or version")
            for _, flag in ipairs(self._configOrder) do
                local encoded, field = data.values[flag], self._configFields[flag]
                if encoded ~= nil then
                    local value = decodeConfigValue(encoded, 0)
                    assert(field.validate(value), "Invalid value for flag " .. flag)
                    table.insert(pending, { field = field, value = value })
                end
            end
            if data.bindings ~= nil then
                assert(type(data.bindings) == "table" and #data.bindings <= 128, "Invalid bindings")
                local count = 0
                for index in pairs(data.bindings) do
                    assert(type(index) == "number" and index >= 1 and index % 1 == 0 and index <= #data.bindings, "Invalid binding index")
                    count = count + 1
                end
                assert(count == #data.bindings, "Sparse bindings")
                bindingRecords = {}
                for _, record in ipairs(data.bindings) do
                    assert(type(record) == "table" and type(record.target) == "string", "Invalid binding")
                    local field = self._configFields[record.target]
                    assert(field and field.notify, "Unknown binding target")
                    local key, value = decodeConfigValue(record.key, 0), decodeConfigValue(record.value, 0)
                    assert(typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode, "Invalid binding key")
                    assert(record.mode == "Toggle" or record.mode == "Hold", "Invalid binding mode")
                    assert(field.validate(value), "Invalid binding value")
                    table.insert(bindingRecords, { Target = record.target, Key = key, Mode = record.mode, Value = value, ValueIsNil = true })
                end
            end
        end)
        if not ok then return false, tostring(err) end
        if self._closePopup then self._closePopup() end
        resetBindings(silent == true)
        if bindingRecords then
            for _, binding in ipairs(self._bindings) do binding._destroyed = true end
            self._bindings = {}
            self._capturingBinding = nil; self._capturingKey = false
        end
        for _, entry in ipairs(pending) do entry.field.set(entry.value, silent == true) end
        if bindingRecords then for _, record in ipairs(bindingRecords) do self:CreateBinding(record) end end
        return true
    end
    function window:EncodeConfig()
        return game:GetService("HttpService"):JSONEncode(self:ExportConfig())
    end
    function window:DecodeConfig(json, silent)
        if type(json) ~= "string" or #json > 1048576 then return false, "Invalid config JSON" end
        local ok, result = pcall(function() return game:GetService("HttpService"):JSONDecode(json) end)
        if not ok then return false, tostring(result) end
        return self:ImportConfig(result, silent)
    end
    local function persistentPresetsAvailable()
        return options.PersistentPresets ~= false and type(writefile) == "function" and type(readfile) == "function"
            and type(isfolder) == "function" and type(makefolder) == "function" and type(listfiles) == "function"
            and type(isfile) == "function" and type(delfile) == "function"
    end
    -- Config names allow arbitrary UTF-8 (the reference list shows CJK and
    -- emoji names); only control characters and path separators are rejected.
    local function validPresetName(name)
        return type(name) == "string" and #name >= 1 and #name <= 64 and not name:find("[%c\\/:*?\"<>|]")
    end
    local function encodePresetFile(name)
        return (name:gsub("[%%c\\/:*?\"<>|]", function(char) return string.format("%%%02X", string.byte(char)) end))
    end
    local function decodePresetFile(stem)
        return (stem:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
    end
    -- File persistence is opt-in and restricted to this library's directory.
    local function presetPath(name)
        if not validPresetName(name) then
            return nil, "Preset name must be 1-64 characters without control characters or path separators"
        end
        return "NeverloseUI/" .. encodePresetFile(name) .. ".json"
    end
    function window:SavePreset(name)
        if not validPresetName(name) then return false, "Invalid preset name" end
        if persistentPresetsAvailable() then
            local ok, err = self:SavePresetFile(name)
            if not ok then return false, err end
        end
        self._presets[name] = self:ExportConfig()
        local meta = self._presetMeta[name] or {}
        self._presetStamp = self._presetStamp + 1
        meta.created = meta.created or self._presetStamp
        meta.modified = self._presetStamp
        self._presetMeta[name] = meta
        self:SetProfile(name)
        return true
    end
    function window:LoadPreset(name, silent)
        local preset = self._presets[name]
        if not preset and persistentPresetsAvailable() then return self:LoadPresetFile(name, silent) end
        if not preset then return false, "Preset not found" end
        local ok, err = self:ImportConfig(preset, silent)
        if ok then self:SetProfile(name) end
        return ok, err
    end
    function window:DeletePreset(name)
        local exists = self._presets[name] ~= nil
        if persistentPresetsAvailable() then
            local path, err = presetPath(name)
            if not path then return false, err end
            local ok, result = pcall(function()
                if isfile(path) then delfile(path); return true end
                return false
            end)
            if not ok then return false, tostring(result) end
            exists = exists or result
        end
        if not exists then return false, "Preset not found" end
        self._presets[name] = nil
        self._presetMeta[name] = nil
        if self._activePreset == name then self:SetProfile("Default") end
        return true
    end
    function window:ListPresets()
        local found, result = {}, {}
        for name in pairs(self._presets) do found[name] = true end
        if persistentPresetsAvailable() then
            local ok, paths = pcall(function() return isfolder("NeverloseUI") and listfiles("NeverloseUI") or {} end)
            if ok and type(paths) == "table" then
                for _, path in ipairs(paths) do
                    if type(path) == "string" then
                        local stem = path:match("([^/\\]+)%.json$")
                        if stem then
                            local name = decodePresetFile(stem)
                            if validPresetName(name) and encodePresetFile(name) == stem then found[name] = true end
                        end
                    end
                end
            end
        end
        for name in pairs(found) do table.insert(result, name) end
        table.sort(result)
        return result
    end
    -- File persistence is opt-in and restricted to this library's directory.
    function window:SavePresetFile(name)
        local path, err = presetPath(name)
        if not path then return false, err end
        if type(writefile) ~= "function" or type(makefolder) ~= "function" or type(isfolder) ~= "function" then
            return false, "Executor file API unavailable"
        end
        local ok, failure = pcall(function()
            if not isfolder("NeverloseUI") then makefolder("NeverloseUI") end
            writefile(path, self:EncodeConfig())
        end)
        if not ok then return false, tostring(failure) end
        return true
    end
    function window:LoadPresetFile(name, silent)
        local path, err = presetPath(name)
        if not path then return false, err end
        if type(readfile) ~= "function" then return false, "Executor file API unavailable" end
        local ok, data = pcall(readfile, path)
        if not ok then return false, tostring(data) end
        local loaded, failure = self:DecodeConfig(data, silent)
        if loaded then
            self._presets[name] = self:ExportConfig()
            self:SetProfile(name)
        end
        return loaded, failure
    end
    -- Returns the stored config table of a preset without applying it.
    function window:ReadPreset(name)
        local data = self._presets[name]
        if data then return data end
        if persistentPresetsAvailable() then
            local path, err = presetPath(name)
            if not path then return nil, err end
            local ok, contents = pcall(readfile, path)
            if not ok then return nil, tostring(contents) end
            local decoded, result = pcall(function()
                return game:GetService("HttpService"):JSONDecode(contents)
            end)
            if not decoded then return nil, tostring(result) end
            self._presets[name] = result
            return result
        end
        return nil, "Preset not found"
    end
    -- Creates a preset from the current config values and selects it. Without
    -- a name, "New config" (with a numeric suffix) is used.
    function window:CreatePreset(name)
        if self._destroyed then return nil, "Window is destroyed" end
        if name == nil then
            local taken = {}
            for _, existing in ipairs(self:ListPresets()) do taken[existing] = true end
            local suffix = 2
            name = "New config"
            while taken[name] do
                name = "New config " .. tostring(suffix)
                suffix = suffix + 1
            end
        end
        if not validPresetName(name) then return nil, "Invalid preset name" end
        if self._presets[name] then return nil, "Preset already exists" end
        local ok, err = self:SavePreset(name)
        if not ok then return nil, err end
        return name
    end
    function window:RenamePreset(oldName, newName)
        if not validPresetName(newName) then return false, "Invalid preset name" end
        if newName == oldName then return true end
        if self._presets[newName] then return false, "Preset already exists" end
        local data, existed = self._presets[oldName], self._presets[oldName] ~= nil
        if persistentPresetsAvailable() then
            local oldPath, err = presetPath(oldName)
            if not oldPath then return false, err end
            local okRead, contents = pcall(readfile, oldPath)
            if okRead then
                existed = true
                local newPath = (presetPath(newName))
                local okWrite, failure = pcall(function()
                    if not isfolder("NeverloseUI") then makefolder("NeverloseUI") end
                    writefile(newPath, contents)
                end)
                if not okWrite then return false, tostring(failure) end
                pcall(function() delfile(oldPath) end)
            end
        end
        if not existed then return false, "Preset not found" end
        if data then
            self._presets[oldName] = nil
            self._presets[newName] = data
        end
        self._presetMeta[newName] = self._presetMeta[oldName]
        self._presetMeta[oldName] = nil
        if self._activePreset == oldName then self:SetProfile(newName) end
        return true
    end
    function window:DuplicatePreset(name)
        local data, err = self:ReadPreset(name)
        if not data then return nil, err end
        local taken = {}
        for _, existing in ipairs(self:ListPresets()) do taken[existing] = true end
        local base = name .. " copy"
        local candidate, suffix = base, 2
        while taken[candidate] do
            candidate = base .. " " .. tostring(suffix)
            suffix = suffix + 1
        end
        if not validPresetName(candidate) then return nil, "Invalid preset name" end
        local copy = {}
        for key, value in pairs(data) do copy[key] = value end
        self._presets[candidate] = copy
        self._presetStamp = self._presetStamp + 1
        self._presetMeta[candidate] = { created = self._presetStamp, modified = self._presetStamp }
        if persistentPresetsAvailable() then
            local okWrite, failure = pcall(function()
                if not isfolder("NeverloseUI") then makefolder("NeverloseUI") end
                writefile(presetPath(candidate), game:GetService("HttpService"):JSONEncode(copy))
            end)
            if not okWrite then
                self._presets[candidate] = nil
                self._presetMeta[candidate] = nil
                return nil, tostring(failure)
            end
        end
        return candidate
    end
    -- JSON of the named preset (or the current state) for sharing/export.
    function window:ExportPresetJSON(name)
        local data = self:ExportConfig()
        if name ~= nil and name ~= self._activePreset then
            local preset, err = self:ReadPreset(name)
            if not preset then return nil, err end
            data = preset
        end
        return game:GetService("HttpService"):JSONEncode(data)
    end
    function window:GetActivePreset() return self._activePreset end
    -- Sort modes: 1 newest, 2 recently modified, 3 alphabetical.
    function window:SetPresetSort(mode)
        self._presetSort = (mode == 2 and 2) or (mode == 3 and 3) or 1
    end
    function window:GetPresetSort() return self._presetSort end
    function window:SortedPresets(filter)
        local names = self:ListPresets()
        if type(filter) == "string" and filter ~= "" then
            local lowered, filtered = string.lower(filter), {}
            for _, name in ipairs(names) do
                if string.find(string.lower(name), lowered, 1, true) then table.insert(filtered, name) end
            end
            names = filtered
        end
        local meta, mode = self._presetMeta, self._presetSort
        if mode == 1 or mode == 2 then
            local key = mode == 1 and "created" or "modified"
            table.sort(names, function(a, b)
                local ma, mb = meta[a], meta[b]
                local va, vb = (ma and ma[key]) or 0, (mb and mb[key]) or 0
                if va ~= vb then return va > vb end
                return a < b
            end)
        else
            table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
        end
        return names
    end
    local accent = typeof(options.Accent) == "Color3" and options.Accent or theme.accent
    local menuKey = options.Keybind or Enum.KeyCode.RightShift
    local gui = create("ScreenGui", { Name = "NeverloseUI", ResetOnSpawn = false, IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100 })
    parentGui(gui)
    window.Gui = gui
    -- Rounded shadow rings sit behind the window; a few extend just under
    -- its translucent edge so the shadow doesn't end in a separate outline.
    local shadow = create("Frame", { Name = "WindowShadow", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(reference.width, reference.height),
        BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
    for i = -3, 5 do
        local ring = create("Frame", { Name = i <= 0 and "ShadowInnerRing" or "ShadowRing", Position = UDim2.fromOffset(-i, -i),
            Size = UDim2.new(1, 2 * i, 1, 2 * i), BackgroundTransparency = 1, BorderSizePixel = 0 }, shadow)
        corner(ring, 16 + i)
        local edge = stroke(ring, Color3.fromRGB(0, 0, 0))
        -- Keep the shadow narrow and subtle; the wider, darker bands looked
        -- like an unfocused halo outside the menu against bright backgrounds.
        if i <= 0 then
            edge.Transparency = 1 - 0.32 * (1 - math.abs(i) / 5)
        else
            local t = i / 6
            edge.Transparency = 1 - 0.16 * (1 - t * t * (3 - 2 * t))
        end
    end
    local shadowScale = create("UIScale", { Scale = 1 }, shadow)
    local root = create("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(reference.width, reference.height),
        BackgroundColor3 = theme.background, BackgroundTransparency = 0.07, BorderSizePixel = 0, Active = true }, gui)
    window.Root = root
    window._shadow = shadow
    bind(window, root:GetPropertyChangedSignal("Position"), function() shadow.Position = root.Position end)
    bind(window, root:GetPropertyChangedSignal("Visible"), function() shadow.Visible = root.Visible end)
    corner(root, 16)
    -- Fluent's acrylic technique: a nearly transparent glass mesh projected
    -- behind this window, combined with near-only depth of field. This is not a
    -- full-screen BlurEffect. See licenses/fluent-mit.txt for attribution.
    local blur, glass, blurMesh
    local acrylicPieces = {}
    local intensity = tonumber(options.BlurIntensity)
    if intensity == nil and tonumber(options.BlurSize) then intensity = tonumber(options.BlurSize) / 12 end
    intensity = math.clamp(intensity or 1, 0, 1)
    -- UIBlur is currently a Studio beta. Some live clients may recognise the
    -- class without rendering the beta feature, so successful Instance.new by
    -- itself is not proof that it works. Try it automatically only in Studio;
    -- BlurMode = "Native" lets callers opt in elsewhere when it is released.
    local preferNative = options.BlurMode == "Native"
    if options.BlurMode == nil then
        local ok, inStudio = pcall(function() return RunService:IsStudio() end)
        preferNative = ok and inStudio
    end
    if options.Blur ~= false and intensity > 0 and preferNative then
        local native
        local ok = pcall(function()
            native = Instance.new("UIBlur")
            native.Name = "NeverloseBackdropBlur"
            native.Strength = intensity <= 1 / 3 and Enum.UIBlurStrength.Light or (intensity <= 2 / 3 and Enum.UIBlurStrength.Medium or Enum.UIBlurStrength.Heavy)
            native.Color = Color3.fromRGB(255, 255, 255)
            native.Transparency = 0
            native.Enabled = true
            native.Parent = root
        end)
        if ok then blur = native else if native then native:Destroy() end end
    end
    if options.Blur ~= false and intensity > 0 and not blur then
        local ok, err = pcall(function()
            blur = create("DepthOfFieldEffect", { Name = "NeverloseAcrylic", FarIntensity = 0,
                InFocusRadius = 0.1, NearIntensity = intensity, Enabled = true }, Lighting)
            -- The source clips blur to a 16px rounded rectangle. A central
            -- Glass slab plus eight bands per edge approximates that mask without
            -- applying a full-screen BlurEffect; Roblox does not expose the
            -- source's framebuffer Gaussian blur to a ScreenGui.
            for i = 1, 17 do
                local part = create("Part", { Name = i == 1 and "NeverloseAcrylicGlass" or "NeverloseAcrylicEdge",
                    Color = Color3.fromRGB(0, 0, 0), Material = Enum.Material.Glass,
                    Size = Vector3.new(1, 1, 0.2), Anchored = true, CanCollide = false,
                    CanTouch = false, CanQuery = false, CastShadow = false, Locked = true, Transparency = 1 })
                table.insert(acrylicPieces, { part = part })
                local mesh = create("SpecialMesh", { MeshType = Enum.MeshType.Brick,
                    Offset = Vector3.new(0, 0, -0.000001) }, part)
                acrylicPieces[#acrylicPieces].mesh = mesh
                if i == 1 then glass, blurMesh = part, mesh end
            end
        end)
        if not ok then
            for _, piece in ipairs(acrylicPieces) do piece.part:Destroy() end
            acrylicPieces = {}; glass, blurMesh = nil, nil
            if blur then blur:Destroy(); blur = nil end
            warn("[Neverlose UI] acrylic blur unavailable: " .. tostring(err))
        end
    end
    window.Blur, window._blurGlass, window._blurPieces = blur, glass, acrylicPieces
    window.BlurMode = not blur and "None" or (glass and "Acrylic" or "Native")
    local function hideAcrylic()
        for _, piece in ipairs(acrylicPieces) do piece.part.Transparency = 1 end
    end
    if glass and blur then
        local warned = false
        local function updateAcrylic()
            local camera = workspace.CurrentCamera
            local pos, size = root.AbsolutePosition, root.AbsoluteSize
            if not gui.Enabled or not root.Visible or not camera or camera.ViewportSize.Y <= 0 or size.X <= 0 or size.Y <= 0 then
                hideAcrylic(); blur.Enabled = false
                return
            end
            if not blur.Enabled then blur.Enabled = true end
            local inset = math.clamp(tonumber(options.BlurInset) or 0, 0, math.max(0, math.min(size.X, size.Y) - 2))
            local left, top = pos.X + inset / 2, pos.Y + inset / 2
            local width, height = size.X - inset, size.Y - inset
            local radius = math.max(0, math.min(16 * size.X / reference.width - inset / 2, width / 2, height / 2))
            local function project(x, y)
                local ray = camera:ScreenPointToRay(x, y)
                return ray.Origin + ray.Direction * 0.001
            end
            local topLeft, topRight, bottomRight = project(left, top), project(left + width, top), project(left + width, top + height)
            local horizontal, vertical = topRight - topLeft, bottomRight - topRight
            local frame = camera.CFrame
            local function place(index, x, y, w, h)
                local piece = acrylicPieces[index]
                if piece.part.Parent ~= camera then piece.part.Parent = camera end
                if w <= 0 or h <= 0 then piece.part.Transparency = 1; return end
                local center = topLeft + horizontal * ((x + w / 2) / width) + vertical * ((y + h / 2) / height)
                piece.part.CFrame = CFrame.fromMatrix(center, frame.XVector, frame.YVector, frame.ZVector)
                piece.mesh.Scale = Vector3.new(horizontal.Magnitude * w / width, vertical.Magnitude * h / height, 0)
                piece.part.Transparency = 1 - 0.02 * intensity
            end
            place(1, 0, radius, width, height - 2 * radius)
            local band = radius / 8
            for i = 0, 7 do
                local y = band * i
                local cut = radius - math.sqrt(math.max(0, radius * radius - (radius - y) * (radius - y)))
                place(2 + i, cut, y, width - 2 * cut, band)
                place(10 + i, cut, height - y - band, width - 2 * cut, band)
            end
        end
        bind(window, RunService.RenderStepped, function()
            local ok, err = pcall(updateAcrylic)
            if not ok then
                hideAcrylic(); blur.Enabled = false
                if not warned then warn("[Neverlose UI] acrylic update failed: " .. tostring(err)); warned = true end
            else warned = false end
        end)
    end
    -- Popups live above the window and outside scrolling/clipping containers.
    local popupLayer = create("Frame", { Name = "PopupLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false }, gui)
    local scale
    local function animatePopup(frame)
        if frame:IsA("CanvasGroup") then
            frame.GroupTransparency = 1
            local target = frame.Position
            frame.Position = UDim2.new(target.X.Scale, target.X.Offset, target.Y.Scale, target.Y.Offset - 6 * scale.Scale)
            local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            TweenService:Create(frame, info, { GroupTransparency = 0 }):Play()
            TweenService:Create(frame, info, { Position = target }):Play()
        end
    end

    local function closePopup()
        local popup = window._popup
        if not popup then return end
        window._popup = nil
        for _, connection in ipairs(popup.connections) do connection:Disconnect() end
        if popup.cleanup then popup.cleanup() end
        local frame = popup.frame
        if frame:IsA("CanvasGroup") then
            local fade = TweenService:Create(frame, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 })
            fade.Completed:Connect(function() frame:Destroy() end)
            fade:Play()
        else
            frame:Destroy()
        end
    end
    window._closePopup = closePopup
    local function updatePopupPosition(popup)
        if window._popup ~= popup then return end
        local anchor = popup.positionAnchor or popup.anchor
        local pos, size = anchor.AbsolutePosition, anchor.AbsoluteSize
        local layerPos, layerSize = popupLayer.AbsolutePosition, popupLayer.AbsoluteSize
        local anchorX, anchorY = pos.X - layerPos.X, pos.Y - layerPos.Y
        local gap = popup.gap or 5
        local margin = popup.referenceFit and 0 or 4
        local x = anchorX
        local y = anchorY + size.Y + gap
        if popup.placement == "right" then
            x = anchorX + size.X + gap
            y = anchorY + (popup.anchorAlign == "bottom" and (size.Y - popup.height) or 0)
            local availableRight = layerSize.X - margin - (anchorX + size.X + gap)
            local availableLeft = anchorX - gap - margin
            if popup.width > availableRight and availableLeft > availableRight then
                x = anchorX - popup.width - gap
            end
            x = math.clamp(x, margin, math.max(margin, layerSize.X - popup.width - margin))
            y = math.clamp(y, margin, math.max(margin, layerSize.Y - popup.height - margin))
            if popup.referenceFit then x, y = math.floor(x), math.floor(y) end
            popup.frame.Position = UDim2.fromOffset(x, y)
            return
        end
        -- Prefer below the triggering control. Only flip above when it does
        -- not fit below and there is more room above the control.
        local availableBelow = layerSize.Y - margin - (anchorY + size.Y + gap)
        local availableAbove = anchorY - gap - margin
        if popup.height > availableBelow and availableAbove > availableBelow then
            y = anchorY - popup.height - gap
        end
        x = math.clamp(x, margin, math.max(margin, layerSize.X - popup.width - margin))
        y = math.clamp(y, margin, math.max(margin, layerSize.Y - popup.height - margin))
        if popup.referenceFit then x, y = math.floor(x), math.floor(y) end
        popup.frame.Position = UDim2.fromOffset(x, y)
    end
    scale = create("UIScale", { Scale = 1 }, root)
    local manualScale = nil
    local function updateScale()
        local camera = workspace.CurrentCamera
        if camera then
            local viewport = camera.ViewportSize
            local size = math.min(1, math.max(0.25, math.min((viewport.X - 20) / 800, (viewport.Y - 20) / 613)))
            scale.Scale = manualScale or size
            shadowScale.Scale = manualScale or size
        end
    end
    updateScale()
    local cameraConnection
    local function observeCamera()
        if cameraConnection then cameraConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        if camera then cameraConnection = bind(window, camera:GetPropertyChangedSignal("ViewportSize"), updateScale) end
        updateScale()
    end
    observeCamera()
    bind(window, workspace:GetPropertyChangedSignal("CurrentCamera"), observeCamera)

    -- Reduce the reference surfaces' transparency by half. The sidebar is
    -- not overpainted, and fully transparent layout and input layers stay hidden.
    local contentSurface = create("Frame", { Name = "ContentSurface", Position = UDim2.fromOffset(reference.sidebar, 0),
        Size = UDim2.new(1, -reference.sidebar, 1, 0), BackgroundColor3 = Color3.fromRGB(15, 15, 20),
        BackgroundTransparency = (1 - 0.63 * 0.7) * 0.5, BorderSizePixel = 0 }, root)
    corner(contentSurface, 16)
    local contentOutline = stroke(contentSurface, Color3.fromRGB(60, 60, 60)); contentOutline.Transparency = 0.765
    local sidebar = create("Frame", { Name = "Sidebar", Size = UDim2.new(0, 170, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, root)
    local logo = create("Frame", { Name = "Logo", Position = UDim2.fromOffset(15, 10), Size = UDim2.fromOffset(35, 35), BackgroundColor3 = Color3.fromRGB(7, 17, 31), BorderSizePixel = 0 }, sidebar)
    corner(logo, 8)
    if options.LogoText then
        local logoText = label(logo, options.LogoText, UDim2.fromScale(1, 1), Color3.fromRGB(225, 242, 255))
        logoText.TextXAlignment = Enum.TextXAlignment.Center; logoText.FontFace = semiboldFont; logoText.TextSize = fontPixels(13, "semibold")
    else renderReferenceLogo(logo) end
    local brand = label(sidebar, options.Title or "Neverlose", UDim2.new(1, -67, 0, 21), theme.text)
    brand.Position = UDim2.fromOffset(60, 13); brand.Size = UDim2.new(1, -65, 0, 17); brand.FontFace = semiboldFont; brand.TextSize = fontPixels(14, "semibold")
    local subbrand = label(sidebar, options.Subtitle or "Fling Things and People", UDim2.new(1, -67, 0, 14), theme.dim)
    subbrand.Name = "Subtitle"
    subbrand.Position = UDim2.fromOffset(60, 32); subbrand.Size = UDim2.new(1, -65, 0, 11); subbrand.FontFace = mediumFont; subbrand.TextSize = fontPixels(8, "medium")
    subbrand.TextColor3 = Color3.fromRGB(115, 115, 125); subbrand.TextTransparency = 1 - 0.785
    create("Frame", { Position = UDim2.fromOffset(10, 55), Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, sidebar)
    local nav = create("ScrollingFrame", { Position = UDim2.fromOffset(10, 66), Size = UDim2.new(1, -20, 1, -131),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = theme.dim, CanvasSize = UDim2.new() }, sidebar)
    local navLayout = list(nav, 5)
    local function updateNav() nav.CanvasSize = UDim2.fromOffset(0, navLayout.AbsoluteContentSize.Y + 4) end
    bind(window, navLayout:GetPropertyChangedSignal("AbsoluteContentSize"), updateNav); updateNav()
    create("Frame", { Position = UDim2.new(0, 10, 1, -56), Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, sidebar)
    local avatar = create("Frame", { Position = UDim2.new(0, 15, 1, -45), Size = UDim2.fromOffset(35, 35), BackgroundColor3 = Color3.fromRGB(17, 34, 62), BorderSizePixel = 0 }, sidebar)
    corner(avatar, 17)
    local avatarText = label(avatar, options.AvatarText or "NL", UDim2.fromScale(1, 1), accent)
    avatarText.TextXAlignment = Enum.TextXAlignment.Center; avatarText.FontFace = semiboldFont; avatarText.TextSize = 11
    local localPlayer = Players.LocalPlayer
    local avatarUrl = options.Avatar
    if not avatarUrl and localPlayer and localPlayer.UserId and localPlayer.UserId > 0 then
        avatarUrl = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(localPlayer.UserId) .. "&w=150&h=150"
    end
    if avatarUrl then
        local avatarImage = create("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = avatarUrl }, avatar)
        corner(avatarImage, 17); avatarText.Visible = false
    end
    local user = label(sidebar, options.User or (Players.LocalPlayer and Players.LocalPlayer.Name) or "User", UDim2.new(1, -75, 0, 19))
    user.Position = UDim2.new(0, 60, 1, -40); user.Size = UDim2.new(1, -85, 0, 13); user.TextSize = fontPixels(13, "medium"); user.FontFace = mediumFont
    local footer = label(sidebar, options.Footer or "Lifetime", UDim2.new(1, -75, 0, 15), theme.dim)
    footer.Position = UDim2.new(0, 60, 1, -26); footer.Size = UDim2.new(1, -85, 0, 11); footer.TextSize = fontPixels(11); footer.TextColor3 = Color3.fromRGB(92, 94, 102)
    local userArrow = icon(sidebar, "chevron-right", UDim2.fromOffset(14, 14), theme.text)
    userArrow.Position = UDim2.new(1, -23, 1, -34)

    -- Header preset controls from presets_ui.h: 35px save segment plus a
    -- selector sized from the active name, with a shared outline and divider.
    local header = create("Frame", { Position = UDim2.fromOffset(170, 0), Size = UDim2.new(1, -170, 0, 55), BackgroundTransparency = 1, Active = true }, root)
    local profile = create("Frame", { Name = "ProfileControl", Position = UDim2.fromOffset(11, 13), Size = UDim2.fromOffset(142, 30), BackgroundTransparency = 1, BorderSizePixel = 0 }, header)
    corner(profile, 6)
    local profileStroke = stroke(profile, Color3.fromRGB(60, 60, 60)); profileStroke.Transparency = 0.765
    local saveIcon = icon(profile, "save", UDim2.fromOffset(14, 14), theme.text); saveIcon.Name = "ProfileSaveIcon"; saveIcon.Position = UDim2.new(0, 10, 0.5, -7)
    create("Frame", { Name = "ProfileDivider", Position = UDim2.fromOffset(35, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.fromRGB(60, 60, 60), BackgroundTransparency = 0.765, BorderSizePixel = 0 }, profile)
    local profileText = label(profile, options.Profile or "Default", UDim2.new(1, -79, 1, 0), theme.text)
    profileText.Name = "ProfileName"; profileText.Position = UDim2.fromOffset(47, 0); profileText.TextSize = fontPixels(13); profileText.FontFace = mediumFont
    local profileArrow = icon(profile, "chevron-down", UDim2.fromOffset(13, 13), theme.text); profileArrow.Name = "ProfileArrow"; profileArrow.Position = UDim2.new(1, -25, 0.5, -6)
    local scope
    local function updateProfileWidth()
        local selectorWidth = math.min(230, referenceTextWidth(profileText.Text, mediumAdvances13) + 11 + 36)
        profile.Size = UDim2.fromOffset(35 + selectorWidth, 30)
        if scope then scope.Position = UDim2.fromOffset(math.max(199, 11 + 35 + selectorWidth + 12), 14) end
    end
    updateProfileWidth()
    scope = create("Frame", { Position = UDim2.fromOffset(199, 14), Size = UDim2.fromOffset(78, 32), BackgroundColor3 = theme.background, BorderSizePixel = 0 }, header)
    corner(scope, 5); stroke(scope)
    scope.Name = "ProfileScope"; scope.Visible = options.ShowScope ~= false
    updateProfileWidth()
    local scopeText = label(scope, options.Scope or "Global", UDim2.new(1, -29, 1, 0), theme.muted)
    scopeText.Position = UDim2.fromOffset(10, 0); scopeText.TextSize = fontPixels(13)
    local scopeArrow = icon(scope, "chevron-down", UDim2.fromOffset(12, 12), theme.muted); scopeArrow.Position = UDim2.new(1, -19, 0.5, -6)
    local search = create("TextBox", { Position = UDim2.new(1, -139, 0, 15), Size = UDim2.fromOffset(104, 30),
        BackgroundColor3 = theme.background, BorderSizePixel = 0, TextColor3 = theme.text, PlaceholderColor3 = theme.muted,
        PlaceholderText = "Search", Text = "", TextSize = fontPixels(13), ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left }, header)
    search.Name = "SearchInput"
    corner(search, 5); padding(search, 0, 6, 0, 8)
    local searchButton = button(header, "", UDim2.fromOffset(24, 26), theme.background)
    searchButton.Name = "SearchButton"; searchButton.BackgroundTransparency = 1
    local searchIcon = icon(searchButton, "search", UDim2.fromOffset(15, 15), theme.muted)
    searchIcon.Position = UDim2.new(0, 4, 0.5, -7)
    local searchOpen = options.SearchCollapsed ~= true
    local function setSearchOpen(open)
        searchOpen = open; search.Visible = open
        searchButton.Position = open and UDim2.new(1, -160, 0, 15) or UDim2.new(1, options.ShowClose == false and -30 or -57, 0, 15)
        if not open then search.Text = "" end
    end
    setSearchOpen(searchOpen)
    bind(window, searchButton.MouseButton1Click, function()
        setSearchOpen(not searchOpen)
        if searchOpen then search:CaptureFocus() end
    end)
    local close = button(header, "", UDim2.fromOffset(23, 25), theme.background)
    close.Name = "CloseButton"
    close.BackgroundTransparency = 1; close.Visible = options.ShowClose ~= false
    close.Position = UDim2.new(1, -26, 0, 17)
    local closeIcon = icon(close, "x", UDim2.fromOffset(13, 13), theme.muted); closeIcon.Position = UDim2.fromOffset(5, 6)
    create("Frame", { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, header)
    -- content_transition.h: 150ms cubic-out fade and a 10px vertical slide.
    local pages = create("CanvasGroup", { Name = "PageTransition", Position = UDim2.fromOffset(170, 55),
        Size = UDim2.new(1, -170, 1, -55), BackgroundTransparency = 1, GroupTransparency = 0, BorderSizePixel = 0 }, root)
    function window:SetVisible(visible)
        if self._destroyed then return end
        gui.Enabled = not not visible
    end
    bind(window, gui:GetPropertyChangedSignal("Enabled"), function()
        if blur then blur.Enabled = gui.Enabled end
        if not gui.Enabled then hideAcrylic() end
        if not gui.Enabled then closePopup(); if window._hideTooltip then window:_hideTooltip(true) end end
    end)
    function window:Toggle() if not self._destroyed then self:SetVisible(not gui.Enabled) end end
    function window:Destroy()
        if self._destroyed then return end
        resetBindings(true)
        self._pageRevision = (self._pageRevision or 0) + 1
        if self._pageTweenConnection then self._pageTweenConnection:Disconnect(); self._pageTweenConnection = nil end
        if self._pageTween then self._pageTween:Cancel(); self._pageTween = nil end
        for _, binding in ipairs(self._bindings) do binding._destroyed = true end
        self._bindings = {}
        self._destroyed = true
        closePopup()
        if self._hideTooltip then self:_hideTooltip(true) end
        for _, connection in ipairs(self._connections) do connection:Disconnect() end
        for _, piece in ipairs(acrylicPieces) do piece.part:Destroy() end
        if blur then blur:Destroy() end
        gui:Destroy()
    end
    function window:SetProfile(name)
        self._activePreset = tostring(name or "Default")
        profileText.Text = self._activePreset
        updateProfileWidth()
    end
    local saveProfile = button(profile, "", UDim2.fromOffset(35, 30), Color3.fromRGB(77, 77, 87))
    saveProfile.Name = "QuickSavePreset"; saveProfile.BackgroundTransparency = 1
    local cassetteIcon = icon(saveProfile, "save", UDim2.fromOffset(14, 14), theme.text)
    cassetteIcon.Name = "QuickSaveIcon"; cassetteIcon.Position = UDim2.fromOffset(10, 8)
    local profileButton = button(profile, "", UDim2.new(1, -35, 1, 0), Color3.fromRGB(77, 77, 87))
    profileButton.Name = "ProfileButton"; profileButton.Position = UDim2.fromOffset(35, 0); profileButton.BackgroundTransparency = 1
    for _, segment in ipairs({ saveProfile, profileButton }) do
        bind(window, segment.MouseEnter, function()
            TweenService:Create(segment, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.45 }):Play()
        end)
        bind(window, segment.MouseLeave, function()
            TweenService:Create(segment, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
        end)
    end
    -- Presets manager popup (presets_ui.h page 0): header tab with the share,
    -- trash and create buttons, a search field with a sort menu, and the preset
    -- list with per-row load/save, rename, duplicate and delete actions.
    local function openProfilePopup()
        if window._popup and window._popup.anchor == profileButton then closePopup(); return end
        closePopup()
        local unit = scale.Scale
        local F = reference.fontHeight
        local frameX, frameY = 6 * unit, 3 * unit
        local H = F + 2 * frameY
        local rowY = 9 * unit
        local rowH = 37 * unit
        local bw, bh = 38 * unit, 28 * unit
        local rowGap, rowX = 5 * unit, 12 * unit
        local pad = 7 * unit
        local query = window._presetSearchText or ""
        local popup = { anchor = profileButton, placement = "below", gap = 5 * unit,
            referenceFit = true, kind = "Presets", connections = {} }
        local width = math.min(310 * unit, math.max(220 * unit, popupLayer.AbsoluteSize.X - 12 * unit))
        local frame = create("CanvasGroup", { Name = "ProfilePopup", Size = UDim2.fromOffset(width, 100 * unit),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(frame, 6 * unit)
        local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
        popup.frame = frame
        popup.width, popup.height = width, 100 * unit
        window._popup = popup
        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
        track(profileButton:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
        track(profileButton:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
        local menu, menuCatch = nil, nil
        local function closeMenu()
            if menu then menu:Destroy(); menu = nil end
            if menuCatch then menuCatch:Destroy(); menuCatch = nil end
        end
        local function openMenu(anchorButton, items, menuName)
            closeMenu()
            menuCatch = create("TextButton", { Name = "PresetMenuCatch", Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 8 }, frame)
            menu = create("Frame", { Name = menuName or "PresetMenu", BackgroundColor3 = Color3.fromRGB(24, 24, 34),
                BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 9 }, frame)
            corner(menu, 6 * unit)
            local menuEdge = stroke(menu, Color3.fromRGB(60, 60, 60)); menuEdge.Transparency = 0.765
            local itemH, menuW = 26 * unit, 130 * unit
            for _, entry in ipairs(items) do
                menuW = math.max(menuW, (referenceTextWidth(entry[1]) + 28) * unit)
            end
            menu.Size = UDim2.fromOffset(menuW, #items * itemH + 6 * unit)
            local relX = anchorButton.AbsolutePosition.X - frame.AbsolutePosition.X + anchorButton.AbsoluteSize.X - menuW
            local relY = anchorButton.AbsolutePosition.Y - frame.AbsolutePosition.Y + anchorButton.AbsoluteSize.Y + 4 * unit
            if relX < 2 * unit then relX = 2 * unit end
            if relY + menu.Size.Y.Offset > frame.Size.Y.Offset then
                relY = anchorButton.AbsolutePosition.Y - frame.AbsolutePosition.Y - menu.Size.Y.Offset - 4 * unit
            end
            menu.Position = UDim2.fromOffset(relX, relY)
            for index, entry in ipairs(items) do
                local item = button(menu, entry[1], UDim2.new(1, -8 * unit, 0, itemH - 2 * unit), theme.control)
                item.Name = "PresetMenuItem"
                item.Position = UDim2.fromOffset(4 * unit, (3 + (index - 1) * itemH) * unit)
                item.BackgroundTransparency = 1; item.TextSize = 14 * unit
                item.TextXAlignment = Enum.TextXAlignment.Left
                item.ZIndex = 10
                padding(item, 0, 8 * unit, 0, 8 * unit)
                track(item.MouseEnter, function()
                    TweenService:Create(item, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.41 }):Play()
                end)
                track(item.MouseLeave, function()
                    TweenService:Create(item, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
                end)
                track(item.MouseButton1Click, function()
                    closeMenu()
                    entry[2]()
                end)
            end
            track(menuCatch.MouseButton1Click, closeMenu)
        end
        local function separator(y)
            create("Frame", { Position = UDim2.fromOffset(pad, y), Size = UDim2.new(1, -2 * pad, 0, unit),
                BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, frame)
        end
        -- Header: presets tab plus share, delete and create buttons.
        local tabIcon = icon(frame, "presets", UDim2.fromOffset(17 * unit, 17 * unit), accent)
        tabIcon.Name = "PresetsIcon"
        tabIcon.Position = UDim2.fromOffset(pad + frameX, pad + math.floor((H - 17 * unit) / 2 + 0.5))
        local tabLabel = label(frame, "Presets", UDim2.fromOffset(150 * unit, H), theme.text)
        tabLabel.Name = "PresetsTitle"; tabLabel.Position = UDim2.fromOffset(pad + frameX + 23 * unit, pad)
        tabLabel.TextSize = fontPixels(13) * unit
        local function headerButton(name, glyph)
            local headerAction = button(frame, "", UDim2.fromOffset(H, H), theme.control)
            headerAction.Name = name; headerAction.BackgroundTransparency = 1
            local glyphImage = icon(headerAction, glyph, UDim2.fromOffset(13 * unit, 13 * unit), theme.text)
            glyphImage.Position = UDim2.fromOffset(math.floor((H - 13 * unit) / 2 + 0.5), math.floor((H - 13 * unit) / 2 + 0.5))
            return headerAction
        end
        local shareButton = headerButton("SharePresetButton", "automatic")
        local trashButton = headerButton("TrashPresetButton", "trash")
        local createButton = headerButton("CreatePresetButton", "plus")
        shareButton.Position = UDim2.fromOffset(width - pad - 3 * H, pad)
        trashButton.Position = UDim2.fromOffset(width - pad - 2 * H, pad)
        createButton.Position = UDim2.fromOffset(width - pad - H, pad)
        separator(pad + H + 6 * unit)
        local searchY = pad + H + 6 * unit + unit + 6 * unit
        local sortButton = button(frame, "", UDim2.fromOffset(H, H), theme.control)
        sortButton.Name = "SortPresetButton"; sortButton.BackgroundTransparency = 1
        sortButton.Position = UDim2.fromOffset(width - pad - H, searchY)
        local sortGlyph = icon(sortButton, "sort", UDim2.fromOffset(15 * unit, 15 * unit), theme.muted)
        sortGlyph.Position = UDim2.fromOffset(math.floor((H - 15 * unit) / 2 + 0.5), math.floor((H - 15 * unit) / 2 + 0.5))
        local searchBox = create("TextBox", { Name = "PresetSearchInput", Position = UDim2.fromOffset(pad, searchY),
            Size = UDim2.new(1, -2 * pad - H - 5 * unit, 0, H), BackgroundColor3 = Color3.fromRGB(26, 26, 36),
            BorderSizePixel = 0, TextColor3 = theme.text, PlaceholderColor3 = theme.muted, PlaceholderText = "Search",
            Text = query, TextSize = fontPixels(13) * unit, ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left }, frame)
        corner(searchBox, 6 * unit); padding(searchBox, 0, 6 * unit, 0, 25 * unit)
        local searchGlyph = icon(searchBox, "search", UDim2.fromOffset(14 * unit, 14 * unit), theme.muted)
        -- UIPadding insets children by its left pad; cancel it so the icon
        -- stays at x=7 and never overlaps the placeholder text.
        searchGlyph.Position = UDim2.fromOffset(7 * unit - 25 * unit, math.floor((H - 14 * unit) / 2 + 0.5))
        separator(searchY + H + 5 * unit)
        local listY = searchY + H + 5 * unit + unit + 6 * unit
        local inner = width - 2 * pad
        local listFrame = create("ScrollingFrame", { Name = "PresetList", Position = UDim2.fromOffset(pad, listY),
            Size = UDim2.fromOffset(inner, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 2, ScrollBarImageColor3 = theme.muted, CanvasSize = UDim2.new() }, frame)
        list(listFrame, rowGap)
        local function startRename(row)
            local renameInput = row:FindFirstChild("PresetRenameInput")
            if renameInput then renameInput.Visible = true; renameInput:CaptureFocus() end
        end
        local function rebuild()
            closeMenu()
            for _, child in ipairs(listFrame:GetChildren()) do
                if child:IsA("GuiObject") then child:Destroy() end
            end
            local names = window:SortedPresets(query)
            local active = window._activePreset
            local total = #names > 0 and (#names * rowH + (#names - 1) * rowGap) or rowH
            local listH = math.min(300 * unit, total)
            listFrame.Size = UDim2.fromOffset(inner, listH)
            listFrame.CanvasSize = UDim2.fromOffset(0, total)
            local height = listY + listH + pad
            frame.Size = UDim2.fromOffset(width, height)
            popup.width, popup.height = width, height
            updatePopupPosition(popup)
            if #names == 0 then
                local empty = label(listFrame, "No saved presets", UDim2.new(1, 0, 0, rowH), theme.dim)
                empty.Name = "PresetEmpty"; empty.TextSize = 14 * unit
                return
            end
            for _, name in ipairs(names) do
                local selected = name == active
                local row = create("Frame", { Name = "PresetRow", Size = UDim2.new(1, 0, 0, rowH),
                    BackgroundTransparency = 1 }, listFrame)
                local fill = create("Frame", { Name = "PresetRowFill", Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Color3.fromRGB(26, 26, 36), BorderSizePixel = 0 }, row)
                corner(fill, 7 * unit)
                local rowStroke = stroke(fill, selected and Color3.fromRGB(120, 120, 130) or Color3.fromRGB(60, 60, 60))
                rowStroke.Transparency = selected and 0.45 or 0.8
                local loadButton = button(row, "", UDim2.fromScale(1, 1), theme.control)
                loadButton.Name = "LoadPresetButton"; loadButton.BackgroundTransparency = 1
                corner(loadButton, 7 * unit)
                local nameW = inner - 2 * rowX - 2 * bw - 8 * unit
                local nameButton = button(row, name, UDim2.fromOffset(nameW, F), theme.control)
                nameButton.Name = "PresetNameButton"; nameButton.Position = UDim2.fromOffset(rowX, rowY)
                nameButton.BackgroundTransparency = 1
                nameButton.TextXAlignment = Enum.TextXAlignment.Left
                nameButton.TextSize = fontPixels(13) * unit
                nameButton.TextColor3 = selected and theme.text or theme.muted
                nameButton.TextTruncate = Enum.TextTruncate.AtEnd
                nameButton.ZIndex = 2
                local moreButton = button(row, "", UDim2.fromOffset(bw, bh), theme.control)
                moreButton.Name = "PresetMoreButton"; moreButton.BackgroundTransparency = 1
                moreButton.Position = UDim2.fromOffset(inner - rowX - 2 * bw, math.floor((rowH - bh) / 2 + 0.5))
                corner(moreButton, 7 * unit); moreButton.ZIndex = 2
                local moreGlyph = icon(moreButton, "more", UDim2.fromOffset(13 * unit, 13 * unit), theme.text)
                moreGlyph.Position = UDim2.fromOffset(math.floor((bw - 13 * unit) / 2 + 0.5), math.floor((bh - 13 * unit) / 2 + 0.5))
                local actionButton = button(row, "", UDim2.fromOffset(bw, bh), theme.control)
                actionButton.Name = "PresetActionButton"; actionButton.BackgroundTransparency = 1
                actionButton.Position = UDim2.fromOffset(inner - rowX - bw, math.floor((rowH - bh) / 2 + 0.5))
                corner(actionButton, 7 * unit); actionButton.ZIndex = 2
                local actionGlyph = icon(actionButton, selected and "save" or "load",
                    UDim2.fromOffset(13 * unit, 13 * unit), selected and theme.text or theme.muted)
                actionGlyph.Position = UDim2.fromOffset(math.floor((bw - 13 * unit) / 2 + 0.5), math.floor((bh - 13 * unit) / 2 + 0.5))
                local renameInput = create("TextBox", { Name = "PresetRenameInput", Size = UDim2.fromOffset(nameW, F),
                    BackgroundColor3 = Color3.fromRGB(33, 33, 50), BorderSizePixel = 0, TextColor3 = theme.text,
                    Text = name, TextSize = fontPixels(13) * unit, ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 3 }, row)
                renameInput.Position = UDim2.fromOffset(rowX, rowY)
                corner(renameInput, 4 * unit); padding(renameInput, 0, 4 * unit, 0, 4 * unit)
                for _, hoverTarget in ipairs({ loadButton, nameButton, moreButton, actionButton }) do
                    track(hoverTarget.MouseEnter, function()
                        TweenService:Create(hoverTarget, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.59 }):Play()
                    end)
                    track(hoverTarget.MouseLeave, function()
                        TweenService:Create(hoverTarget, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
                    end)
                end
                local function loadRow()
                    if window:LoadPreset(name) then closePopup() end
                end
                track(loadButton.MouseButton1Click, loadRow)
                track(nameButton.MouseButton1Click, function()
                    if window._activePreset == name then startRename(row) else loadRow() end
                end)
                track(renameInput.FocusLost, function()
                    renameInput.Visible = false
                    if window:RenamePreset(name, renameInput.Text) then rebuild()
                    else renameInput.Text = name end
                end)
                track(actionButton.MouseButton1Click, function()
                    if window._activePreset == name then
                        window:SavePreset(name)
                        rebuild()
                    else loadRow() end
                end)
                track(moreButton.MouseButton1Click, function()
                    openMenu(moreButton, {
                        { "Load", loadRow },
                        { "Save current", function() window:SavePreset(name); rebuild() end },
                        { "Rename", function() startRename(row) end },
                        { "Duplicate", function() window:DuplicatePreset(name); rebuild() end },
                        { "Delete", function() window:DeletePreset(name); rebuild() end },
                    }, "PresetRowMenu")
                end)
            end
        end
        track(createButton.MouseButton1Click, function()
            local created = window:CreatePreset()
            if created then
                query = ""
                searchBox.Text = ""
                rebuild()
                for _, child in ipairs(listFrame:GetChildren()) do
                    if child.Name == "PresetRow" then
                        local candidate = child:FindFirstChild("PresetNameButton")
                        if candidate and candidate.Text == created then startRename(child) end
                    end
                end
            end
        end)
        track(trashButton.MouseButton1Click, function()
            if window._activePreset then window:DeletePreset(window._activePreset) end
            rebuild()
        end)
        track(shareButton.MouseButton1Click, function()
            local json = window:ExportPresetJSON(window._activePreset)
            if json and type(setclipboard) == "function" then pcall(setclipboard, json) end
        end)
        track(sortButton.MouseButton1Click, function()
            openMenu(sortButton, {
                { "Newest", function() window:SetPresetSort(1); rebuild() end },
                { "Recently modified", function() window:SetPresetSort(2); rebuild() end },
                { "Alphabetical", function() window:SetPresetSort(3); rebuild() end },
            }, "PresetSortMenu")
        end)
        track(searchBox:GetPropertyChangedSignal("Text"), function()
            query = searchBox.Text
            window._presetSearchText = query
            rebuild()
        end)
        rebuild()
        updatePopupPosition(popup)
        animatePopup(frame)
    end
    bind(window, profileButton.MouseButton1Click, openProfilePopup)

    -- Account settings popup (account_ui.h): the sidebar profile opens the
    -- language and scale rows with their value submenus, plus the style and
    -- safe-mode rows.
    local accountValues = { Language = "English", MenuScale = "Auto", ESPScale = "Auto", WindowsScale = "Auto", Units = "Auto", SafeMode = "Automatic", Style = true, Synchronization = true }
    window.Account = accountValues
    local accountOptions = {
        Language = { "English", "Russian", "Chinese" },
        MenuScale = { "Auto", "75%", "100%", "125%", "150%", "175%", "200%" },
        ESPScale = { "Auto", "75%", "100%", "125%", "150%", "175%", "200%" },
        WindowsScale = { "Auto", "75%", "100%", "125%", "150%", "175%", "200%" },
        Units = { "Auto", "2D", "3D" },
        SafeMode = { "Automatic", "Always", "Off" },
    }
    local accountRowDefs = {
        { key = "Language", icon = "globe" },
        { key = "MenuScale", icon = "preview-universal" },
        { key = "ESPScale", icon = "image" },
        { key = "WindowsScale", icon = "layers" },
        { key = "Units", icon = "circle-dot" },
        { key = "Style", icon = "settings", toggle = true, gear = true },
        { key = "SafeMode", icon = "mark" },
        { key = "Synchronization", icon = "user", toggle = true },
        { key = "About", icon = "circle-dot", plain = true },
        { key = "Chat", icon = "more", plain = true },
    }
    local sidebarProfile = button(sidebar, "", UDim2.new(1, -20, 0, 45), theme.control)
    sidebarProfile.Name = "SidebarProfileButton"; sidebarProfile.Position = UDim2.new(0, 10, 1, -52)
    sidebarProfile.BackgroundTransparency = 1
    corner(sidebarProfile, 8)
    bind(window, sidebarProfile.MouseEnter, function()
        TweenService:Create(sidebarProfile, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.59 }):Play()
    end)
    bind(window, sidebarProfile.MouseLeave, function()
        TweenService:Create(sidebarProfile, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
    end)
    local function openAccountPopup()
        if window._popup and window._popup.anchor == sidebarProfile then closePopup(); return end
        closePopup()
        local unit = scale.Scale
        local width = math.min(232 * unit, math.max(190 * unit, popupLayer.AbsoluteSize.X - 12 * unit))
        local headerH, rowH, pad = 58 * unit, 32 * unit, 7 * unit
        local height = headerH + #accountRowDefs * rowH + pad
        local popup = { anchor = sidebarProfile, placement = "right", anchorAlign = "bottom", gap = 2 * unit,
            referenceFit = true, kind = "Account", connections = {} }
        local frame = create("CanvasGroup", { Name = "AccountPopup", Size = UDim2.fromOffset(width, height),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(frame, 6 * unit)
        local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
        popup.frame = frame
        popup.width, popup.height = width, height
        window._popup = popup
        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
        track(sidebarProfile:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
        track(sidebarProfile:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
        local menu, menuCatch = nil, nil
        local function closeMenu()
            if menu then menu:Destroy(); menu = nil end
            if menuCatch then menuCatch:Destroy(); menuCatch = nil end
        end
        -- Header: avatar, account name, subscription line and the renew link.
        local avatar = create("Frame", { Name = "AccountAvatar", Position = UDim2.fromOffset(12 * unit, 12 * unit),
            Size = UDim2.fromOffset(34 * unit, 34 * unit), BackgroundColor3 = Color3.fromRGB(17, 34, 62), BorderSizePixel = 0 }, frame)
        corner(avatar, 17 * unit)
        local avatarText = label(avatar, options.AvatarText or "NL", UDim2.fromScale(1, 1), accent)
        avatarText.TextXAlignment = Enum.TextXAlignment.Center; avatarText.FontFace = semiboldFont; avatarText.TextSize = 11 * unit
        local avatarUrl = options.Avatar
        if not avatarUrl and Players.LocalPlayer and Players.LocalPlayer.UserId and Players.LocalPlayer.UserId > 0 then
            avatarUrl = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Players.LocalPlayer.UserId) .. "&w=150&h=150"
        end
        if avatarUrl then
            local avatarImage = create("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = avatarUrl }, avatar)
            corner(avatarImage, 17 * unit); avatarText.Visible = false
        end
        local accountName = label(frame, options.User or (Players.LocalPlayer and Players.LocalPlayer.Name) or "User", UDim2.new(1, -60 * unit, 0, 15 * unit), theme.text)
        accountName.Position = UDim2.fromOffset(54 * unit, 8 * unit); accountName.TextSize = fontPixels(13); accountName.FontFace = mediumFont
        local till = label(frame, options.Subscription or "Till: January 08 2026", UDim2.new(1, -60 * unit, 0, 13 * unit), accent)
        till.Position = UDim2.fromOffset(54 * unit, 25 * unit); till.TextSize = fontPixels(10)
        local renew = button(frame, "Renew", UDim2.fromOffset(44 * unit, 13 * unit), accent)
        renew.Name = "AccountRenew"; renew.Position = UDim2.fromOffset(54 * unit, 40 * unit)
        renew.BackgroundTransparency = 1; renew.TextSize = fontPixels(10); renew.TextXAlignment = Enum.TextXAlignment.Left
        track(renew.MouseButton1Click, function() callback(options.Renew) end)
        local function applyScaleValue(value)
            accountValues.MenuScale = value
            local percent = tonumber(tostring(value):match("^(%d+)%%$"))
            manualScale = percent and math.max(0.25, percent / 100) or nil
            updateScale()
        end
        local rowButtons = {}
        for index, def in ipairs(accountRowDefs) do
            local y = headerH + (index - 1) * rowH
            local rowIcon = icon(frame, def.icon, UDim2.fromOffset(14 * unit, 14 * unit), theme.muted)
            rowIcon.Position = UDim2.fromOffset(12 * unit, y + 9 * unit)
            local rowLabel = label(frame, def.key == "ESPScale" and "ESP Scale" or def.key == "MenuScale" and "Menu Scale"
                or def.key == "WindowsScale" and "Windows Scale" or def.key == "SafeMode" and "Safe Mode"
                or def.key, UDim2.new(1, -110 * unit, 0, rowH), theme.text)
            rowLabel.Position = UDim2.fromOffset(34 * unit, y); rowLabel.TextSize = fontPixels(13)
            if def.toggle then
                if def.gear then
                    local gearButton = button(frame, "", UDim2.fromOffset(22 * unit, 22 * unit), theme.control)
                    gearButton.Name = "AccountStyleGear"; gearButton.Position = UDim2.fromOffset(width - 76 * unit, y + 5 * unit)
                    gearButton.BackgroundTransparency = 1; gearButton.ZIndex = 3
                    corner(gearButton, 6 * unit)
                    local gearGlyph = icon(gearButton, "settings", UDim2.fromOffset(13 * unit, 13 * unit), theme.text)
                    gearGlyph.Position = UDim2.fromOffset(math.floor((22 - 13) / 2 + 0.5) * unit, math.floor((22 - 13) / 2 + 0.5) * unit)
                end
                local toggle = create("Frame", { Name = "AccountToggle" .. def.key, Position = UDim2.fromOffset(width - 46 * unit, y + 6 * unit),
                    Size = UDim2.fromOffset(32 * unit, 20 * unit), BackgroundColor3 = accountValues[def.key] and accent or Color3.fromRGB(55, 55, 68), BorderSizePixel = 0 }, frame)
                corner(toggle, 10 * unit)
                local knob = create("Frame", { Position = accountValues[def.key] and UDim2.fromOffset(14 * unit, 2 * unit) or UDim2.fromOffset(2 * unit, 2 * unit),
                    Size = UDim2.fromOffset(16 * unit, 16 * unit), BackgroundColor3 = Color3.fromRGB(232, 232, 238), BorderSizePixel = 0 }, toggle)
                corner(knob, 8 * unit)
                local toggleHit = button(frame, "", UDim2.fromOffset(width - 52 * unit, rowH), theme.control)
                toggleHit.Name = "AccountToggleHit"; toggleHit.Position = UDim2.fromOffset(0, y)
                toggleHit.BackgroundTransparency = 1
                track(toggleHit.MouseButton1Click, function()
                    accountValues[def.key] = not accountValues[def.key]
                    local on = accountValues[def.key]
                    TweenService:Create(toggle, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
                        { BackgroundColor3 = on and accent or Color3.fromRGB(55, 55, 68) }):Play()
                    knob.Position = on and UDim2.fromOffset(14 * unit, 2 * unit) or UDim2.fromOffset(2 * unit, 2 * unit)
                end)
            else
                local value = label(frame, def.plain and "" or tostring(accountValues[def.key] or "Auto"),
                    UDim2.fromOffset(70 * unit, rowH), theme.muted)
                value.Name = "AccountValue" .. def.key
                value.Position = UDim2.fromOffset(width - 100 * unit, y); value.TextSize = fontPixels(13)
                value.TextXAlignment = Enum.TextXAlignment.Right
                if not def.plain then
                    local arrow = icon(frame, "chevron-right", UDim2.fromOffset(11 * unit, 11 * unit), theme.muted)
                    arrow.Position = UDim2.fromOffset(width - 22 * unit, y + 10 * unit)
                end
                local hit = button(frame, "", UDim2.new(1, -24 * unit, 0, rowH), theme.control)
                hit.Name = "AccountRow" .. def.key; hit.Position = UDim2.fromOffset(0, y)
                hit.BackgroundTransparency = 1
                rowButtons[def.key] = hit
                if not def.plain then
                    track(hit.MouseButton1Click, function()
                        closeMenu()
                        local items = accountOptions[def.key] or {}
                        menuCatch = create("TextButton", { Name = "AccountMenuCatch", Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 8 }, frame)
                        menu = create("Frame", { Name = "AccountMenu", BackgroundColor3 = Color3.fromRGB(24, 24, 34),
                            BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 9 }, frame)
                        corner(menu, 6 * unit)
                        local menuEdge = stroke(menu, Color3.fromRGB(60, 60, 60)); menuEdge.Transparency = 0.765
                        local itemH, menuW = 32 * unit, 120 * unit
                        for _, entry in ipairs(items) do
                            menuW = math.max(menuW, (referenceTextWidth(entry) + 28) * unit)
                        end
                        menu.Size = UDim2.fromOffset(menuW, #items * itemH + 6 * unit)
                        local relX = width - 2 * unit
                        local relY = y
                        if relY + menu.Size.Y.Offset > frame.Size.Y.Offset then relY = math.max(0, frame.Size.Y.Offset - menu.Size.Y.Offset) end
                        menu.Position = UDim2.fromOffset(relX, relY)
                        for itemIndex, entry in ipairs(items) do
                            local item = button(menu, entry, UDim2.new(1, -8 * unit, 0, itemH - 2 * unit), theme.control)
                            item.Name = "AccountMenuItem"
                            item.Position = UDim2.fromOffset(4 * unit, (3 + (itemIndex - 1) * itemH) * unit)
                            item.BackgroundTransparency = 1; item.TextSize = 13 * unit
                            item.TextXAlignment = Enum.TextXAlignment.Left
                            item.ZIndex = 10
                            padding(item, 0, 8 * unit, 0, 8 * unit)
                            if entry == tostring(accountValues[def.key] or "Auto") then item.TextColor3 = theme.text end
                            track(item.MouseEnter, function()
                                TweenService:Create(item, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.41 }):Play()
                            end)
                            track(item.MouseLeave, function()
                                TweenService:Create(item, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
                            end)
                            track(item.MouseButton1Click, function()
                                closeMenu()
                                accountValues[def.key] = entry
                                value.Text = entry
                                if def.key == "MenuScale" then applyScaleValue(entry) end
                            end)
                        end
                        track(menuCatch.MouseButton1Click, closeMenu)
                    end)
                end
            end
        end
        updatePopupPosition(popup)
        animatePopup(frame)
    end
    bind(window, sidebarProfile.MouseButton1Click, openAccountPopup)
    bind(window, saveProfile.MouseButton1Click, function()
        local ok, err = window:SavePreset(profileText.Text)
        if not ok then warn("[Neverlose UI] unable to save preset: " .. tostring(err)) end
    end)
    bind(window, UserInputService.InputBegan, function(input, processed)
        if window._capturingBinding then
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            local binding = window._capturingBinding
            window._capturingBinding = nil; window._capturingKey = false; window._lastCapturedInput = input
            task.defer(function() if window._lastCapturedInput == input then window._lastCapturedInput = nil end end)
            binding:SetKey(input.KeyCode == Enum.KeyCode.Escape and Enum.KeyCode.Unknown or input.KeyCode)
            if window._popup and window._popup.refresh then window._popup.refresh() end
            return
        end
        if processed or window._capturingKey or window._lastCapturedInput == input or
            (window._popup and window._popup.kind == "BindingEditor") then return end
        if type(UserInputService.GetFocusedTextBox) == "function" and UserInputService:GetFocusedTextBox() then return end
        for _, binding in ipairs(window:GetBindings()) do
            if not binding._destroyed and input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == binding._key and not binding._down then
                binding._down = true
                if binding._mode == "Hold" then binding:_activate(true)
                else binding:_activate(not binding._active) end
            end
        end
    end)
    bind(window, UserInputService.InputEnded, function(input)
        for _, binding in ipairs(window:GetBindings()) do
            if not binding._destroyed and input.KeyCode == binding._key then
                binding._down = false
                if binding._mode == "Hold" then binding:_activate(false) end
            end
        end
    end)
    bind(window, UserInputService.WindowFocusReleased, function()
        if window._capturingBinding then
            window._capturingBinding = nil; window._capturingKey = false
            if window._popup and window._popup.refresh then window._popup.refresh() end
        end
        resetBindings(false)
    end)
    bind(window, close.MouseButton1Click, function() window:SetVisible(false) end)
    bind(window, UserInputService.InputBegan, function(input, processed)
        if not processed and not window._capturingKey and window._lastCapturedInput ~= input and input.KeyCode == menuKey then window:Toggle() end
    end)
    local dragging, dragStart, startPosition, dragInput
    bind(window, header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            closePopup()
            dragging, dragStart, startPosition, dragInput = true, input.Position, root.Position, input
        end
    end)
    bind(window, UserInputService.InputEnded, function(input) if input == dragInput then dragging = false end end)
    bind(window, UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
            local delta = input.Position - dragStart
            root.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
    bind(window, UserInputService.InputBegan, function(input)
        local popup = window._popup
        if not popup or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
        local p = input.Position
        local function contains(object)
            local position, size = object.AbsolutePosition, object.AbsoluteSize
            return p.X >= position.X and p.X <= position.X + size.X and p.Y >= position.Y and p.Y <= position.Y + size.Y
        end
        if not contains(popup.frame) and not contains(popup.anchor) then closePopup() end
    end)
    local function updateSeparators(section)
        local previousVisible = false
        for _, entry in ipairs(section._entries) do
            if entry.separator then entry.separator.Visible = entry.object.Visible and previousVisible end
            previousVisible = previousVisible or entry.object.Visible
        end
    end
    local function applySearch()
        closePopup()
        if window._hideTooltip then window:_hideTooltip(true) end
        local query = string.lower(search.Text)
        for _, section in ipairs(window._sections) do
            local any = false
            for _, entry in ipairs(section._entries) do
                local visible = entry.userVisible ~= false and (query == "" or string.find(string.lower(entry.name), query, 1, true) ~= nil)
                entry.object.Visible = visible
                any = any or visible
            end
            updateSeparators(section)
            section._wrapper.Visible = any or (query == "" and #section._entries == 0)
        end
    end
    bind(window, search:GetPropertyChangedSignal("Text"), applySearch)

    -- 245px SV square with hue on the right, opacity below and editable footer.
    -- Components live in the unscaled popup layer, so all offsets use unit.
    window._savedColors = {}
    local openColorPicker
    local function renderSettingsBody(frame, settings, unit, contentW, y)
        local x = 10 * unit
        local index = 1
        local function makeValue(d)
            if (d.Type or "Toggle") == "Multi" then
                local copy = {}
                if type(d.Default) == "table" then for _, v in ipairs(d.Default) do table.insert(copy, v) end end
                return copy
            end
            return d.Default
        end
        local function attachRowColor(rowFrame, dd, posX, posY, silentDefault, storage, flag)
            storage = storage or "_value"
            dd[storage] = dd[storage] or dd.Default or dd.Color or accent
            dd._alpha = dd._alpha or 1
            local swatch = button(rowFrame, "", UDim2.fromOffset(16 * unit, 16 * unit), dd[storage])
            swatch.Name = "SettingsColorSwatch"; swatch.Position = UDim2.fromOffset(posX, posY)
            swatch:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 5 * unit)
            local item = {}
            function item:GetColor() return dd[storage] end
            function item:SetColor(c, silent)
                if typeof(c) ~= "Color3" then return end
                dd[storage] = c; swatch.BackgroundColor3 = c
                if flag then publishValue(flag, dd[storage], dd.Callback, silent) end
            end
            function item:GetAlpha() return dd._alpha end
            function item:SetAlpha(a) dd._alpha = a end
            dd._pickerItem = item
            bind(window, swatch.MouseButton1Click, function()
                openColorPicker(swatch, function() return item:GetColor() end, function(v) item:SetColor(v) end,
                    function() return item:GetAlpha() end, function(v) item:SetAlpha(v) end)
            end)
            if flag then
                registerConfigField(flag, function() return item:GetColor() end,
                    function(v, silent) item:SetColor(v, silent) end,
                    function(v) return typeof(v) == "Color3" end,
                    function(silent) item:SetColor(dd[storage], silent) end)
            end
            if silentDefault then item:SetColor(dd[storage], true) end
            return swatch
        end
        while index <= #settings do
            local d = settings[index]
            local kind = d.Type or "Toggle"
            if kind == "Combo" or kind == "Multi" then
                local titleLabel = label(frame, d.Name or "", UDim2.fromOffset(contentW, 16 * unit), theme.dim)
                titleLabel.Position = UDim2.fromOffset(x, y); titleLabel.TextSize = fontPixels(12) * unit
                titleLabel.TextXAlignment = Enum.TextXAlignment.Left
                y = y + 18 * unit
                local px, py = x, y
                local value = makeValue(d)
                if kind == "Combo" and value == nil then value = d.Options and d.Options[1] end
                local pills = {}
                for _, option in ipairs(d.Options or {}) do
                    local pw = (referenceTextWidth(tostring(option)) + 22) * unit
                    if px + pw > x + contentW then px = x; py = py + 34 * unit end
                    local pill = button(frame, tostring(option), UDim2.fromOffset(pw, 28 * unit), Color3.fromRGB(26, 26, 36))
                    pill.Name = "SettingsPill"; pill.Position = UDim2.fromOffset(px, py)
                    pill.TextSize = fontPixels(13) * unit; pill.BackgroundTransparency = 0.35
                    pill:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8 * unit)
                    local pillStroke = stroke(pill, Color3.fromRGB(43, 42, 56)); pillStroke.Transparency = 0.4
                    table.insert(pills, { pill = pill, option = option })
                    px = px + pw + 7 * unit
                end
                local pillsFirst = true
                local function refreshPills()
                    for _, p in ipairs(pills) do
                        local on = kind == "Multi" and (table.find(value, p.option) ~= nil) or (kind == "Combo" and value == p.option)
                        local props = {
                            BackgroundTransparency = on and 0 or 0.35,
                            BackgroundColor3 = on and Color3.fromRGB(33, 33, 50) or Color3.fromRGB(26, 26, 36),
                            TextColor3 = on and theme.text or Color3.fromRGB(185, 185, 192),
                        }
                        if pillsFirst then
                            for k, v in pairs(props) do p.pill[k] = v end
                        else
                            TweenService:Create(p.pill, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
                        end
                    end
                    pillsFirst = false
                end
                local function publish(silent) publishValue(d.Flag, value, d.Callback, silent) end
                for _, p in ipairs(pills) do
                    bind(window, p.pill.MouseButton1Click, function()
                        if kind == "Multi" then
                            local at = table.find(value, p.option)
                            if at then table.remove(value, at) else table.insert(value, p.option) end
                        else value = p.option end
                        publish(); refreshPills()
                    end)
                end
                refreshPills()
                registerConfigField(d.Flag, function()
                    if kind == "Multi" then local copy = {}; for _, v in ipairs(value) do table.insert(copy, v) end; return copy end
                    return value
                end, function(v, silent)
                    if kind == "Multi" then value = makeValue({ Type = "Multi", Default = v })
                    else value = v end
                    refreshPills(); publish(silent)
                end, function(v)
                    return kind == "Multi" and type(v) == "table" or type(v) == "string"
                end, function(silent) publish(silent) end)
                publish(true)
                y = py + 28 * unit + 10 * unit
            else
                local group = {}
                while index <= #settings do
                    local dd = settings[index]
                    local kk = dd.Type or "Toggle"
                    if kk == "Combo" or kk == "Multi" then break end
                    table.insert(group, dd); index = index + 1
                end
                index = index - 1
                local rowHs, cardH = {}, 9 * unit
                for i, dd in ipairs(group) do
                    rowHs[i] = 32 * unit
                    if i > 1 and (dd.Type or "Toggle") == "Slider" then cardH = cardH + 12 * unit end
                    cardH = cardH + rowHs[i]
                end
                local card = create("Frame", { Name = "SettingsCard", Position = UDim2.fromOffset(x, y),
                    Size = UDim2.fromOffset(contentW, cardH), BackgroundColor3 = Color3.fromRGB(26, 26, 36), BorderSizePixel = 0 }, frame)
                corner(card, 15 * unit)
                local cy = 6 * unit
                for i, dd in ipairs(group) do
                    local kind2 = dd.Type or "Toggle"
                    if i > 1 and kind2 == "Slider" then cy = cy + 12 * unit end
                    local rowFrame = create("Frame", { Name = "SettingsRow", Position = UDim2.fromOffset(0, cy),
                        Size = UDim2.fromOffset(contentW, rowHs[i]), BackgroundTransparency = 1, BorderSizePixel = 0 }, card)
                    local labelX = 12 * unit
                    if dd.Icon then
                        local rowIcon = icon(rowFrame, dd.Icon, UDim2.fromOffset(14 * unit, 14 * unit), theme.text)
                        rowIcon.Name = "SettingsRowIcon"; rowIcon.Position = UDim2.fromOffset(12 * unit, (rowHs[i] - 14 * unit) / 2)
                        labelX = 34 * unit
                    end
                    local function publishD(silent) publishValue(dd.Flag, dd._value, dd.Callback, silent) end
                    if kind2 == "Slider" then
                        local nameLabel = label(rowFrame, dd.Name or "", UDim2.fromOffset(contentW - labelX - 120 * unit, rowHs[i]), theme.text)
                        nameLabel.Position = UDim2.fromOffset(labelX, 0); nameLabel.TextSize = fontPixels(13) * unit
                        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
                        local trackW = 100 * unit
                        local trackBar = create("Frame", { Name = "SettingsSliderTrack",
                            Position = UDim2.fromOffset(contentW - 11 * unit - trackW, rowHs[i] / 2 - 2 * unit),
                            Size = UDim2.fromOffset(trackW, 5 * unit), BackgroundColor3 = Color3.fromRGB(38, 36, 47), BorderSizePixel = 0 }, rowFrame)
                        corner(trackBar, 3)
                        local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent, BorderSizePixel = 0 }, trackBar); corner(fill, 3)
                        local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
                            Size = UDim2.fromOffset(12 * unit, 12 * unit), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, trackBar); corner(knob, 6 * unit)
                        local chip = button(rowFrame, "", UDim2.fromOffset(32 * unit, 18 * unit), Color3.fromRGB(22, 22, 30))
                        chip.Name = "SettingsSliderChip"; chip.TextSize = fontPixels(12) * unit
                        chip:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 6 * unit)
                        local minV, maxV = dd.Min or 0, dd.Max or 100
                        local step = dd.Step or 0
                        if step <= 0 and minV % 1 == 0 and maxV % 1 == 0 then step = 1 end
                        dd._value = dd.Default or minV
                        local function quantize(v)
                            if step > 0 then v = minV + math.floor((v - minV) / step + 0.5) * step end
                            return math.clamp(v, minV, maxV)
                        end
                        local sliderFirst = true
                        local function renderSlider()
                            local t = maxV > minV and (dd._value - minV) / (maxV - minV) or 0
                            local text = tostring(math.floor(dd._value * 100 + 0.5) / 100) .. (dd.Suffix or "")
                            chip.Text = text
                            local cw = math.max(30, referenceTextWidth(text) + 20) * unit
                            local knobCenter = contentW - 11 * unit - trackW + t * trackW
                            local chipPos = UDim2.fromOffset(math.clamp(knobCenter - cw / 2, 0, contentW - cw), -12 * unit)
                            if sliderFirst then
                                sliderFirst = false
                                fill.Size = UDim2.fromScale(t, 1); knob.Position = UDim2.fromScale(t, 0.5)
                                chip.Size = UDim2.fromOffset(cw, 18 * unit); chip.Position = chipPos
                            else
                                local info = TweenInfo.new(0.12, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
                                TweenService:Create(fill, info, { Size = UDim2.fromScale(t, 1) }):Play()
                                TweenService:Create(knob, info, { Position = UDim2.fromScale(t, 0.5) }):Play()
                                TweenService:Create(chip, info, { Size = UDim2.fromOffset(cw, 18 * unit), Position = chipPos }):Play()
                            end
                        end
                        local function setValue(v, silent)
                            dd._value = quantize(tonumber(v) or minV); renderSlider(); publishD(silent)
                        end
                        dd._setValue = setValue
                        local dragging = false
                        local function fromInput(inputObject)
                            if not inputObject.Position then return end
                            local pt, size = trackBar.AbsolutePosition, trackBar.AbsoluteSize
                            if size.X <= 0 then return end
                            setValue(minV + math.clamp((inputObject.Position.X - pt.X) / size.X, 0, 1) * (maxV - minV))
                        end
                        bind(window, trackBar.InputBegan, function(inputObject)
                            if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
                                dragging = true; fromInput(inputObject)
                            end
                        end)
                        bind(window, UserInputService.InputChanged, function(inputObject)
                            if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then fromInput(inputObject) end
                        end)
                        bind(window, UserInputService.InputEnded, function(inputObject)
                            if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then dragging = false end
                        end)
                        registerConfigField(dd.Flag, function() return dd._value end,
                            function(v, silent) setValue(v, silent) end,
                            function(v) return type(v) == "number" end,
                            function(silent) publishD(silent) end)
                        setValue(dd._value, true)
                    elseif kind2 == "Color" then
                        local nameLabel = label(rowFrame, dd.Name or "", UDim2.fromOffset(contentW - labelX - 40 * unit, rowHs[i]), theme.text)
                        nameLabel.Position = UDim2.fromOffset(labelX, 0); nameLabel.TextSize = fontPixels(13) * unit
                        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
                        attachRowColor(rowFrame, dd, contentW - 32 * unit, (rowHs[i] - 16 * unit) / 2, true, "_value", dd.Flag)
                    else
                        dd._value = dd.Default and true or false
                        local nameLabel = label(rowFrame, dd.Name or "", UDim2.fromOffset(contentW - labelX - 86 * unit, rowHs[i]), theme.text)
                        nameLabel.Position = UDim2.fromOffset(labelX, 0); nameLabel.TextSize = fontPixels(13) * unit
                        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
                        if typeof(dd.Color) == "Color3" then
                            attachRowColor(rowFrame, dd, contentW - 74 * unit, (rowHs[i] - 16 * unit) / 2, true, "_color", dd.ColorFlag)
                        end
                        local hit = button(rowFrame, "", UDim2.fromOffset(32 * unit, 20 * unit), theme.control)
                        hit.Name = "SettingsToggleHit"; hit.Position = UDim2.fromOffset(contentW - 48 * unit, (rowHs[i] - 20 * unit) / 2)
                        corner(hit, 10 * unit)
                        local knob = create("Frame", { Name = "SettingsToggleKnob", AnchorPoint = Vector2.new(0, 0.5),
                            Position = UDim2.new(0, 2 * unit, 0.5, 0), Size = UDim2.fromOffset(17 * unit, 17 * unit),
                            BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, hit)
                        corner(knob, 9 * unit)
                        local toggleFirst = true
                        local function renderToggle()
                            local trackColor = dd._value and accent or theme.control
                            local knobPosition = dd._value and UDim2.new(1, -19 * unit, 0.5, 0) or UDim2.new(0, 2 * unit, 0.5, 0)
                            if toggleFirst then
                                toggleFirst = false
                                hit.BackgroundColor3 = trackColor; knob.Position = knobPosition
                            else
                                local info = TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
                                TweenService:Create(hit, info, { BackgroundColor3 = trackColor }):Play()
                                TweenService:Create(knob, info, { Position = knobPosition }):Play()
                            end
                        end
                        local function setValue(v, silent)
                            dd._value = not not v; renderToggle(); publishD(silent)
                        end
                        dd._setValue = setValue
                        bind(window, hit.MouseButton1Click, function() setValue(not dd._value) end)
                        registerConfigField(dd.Flag, function() return dd._value end,
                            function(v, silent) setValue(v, silent) end,
                            function(v) return type(v) == "boolean" end,
                            function(silent) publishD(silent) end)
                        setValue(dd._value, true)
                    end
                    cy = cy + rowHs[i]
                end
                y = y + cardH + 10 * unit
            end
            index = index + 1
        end
        return y
    end
    local function openSettingsPopup(anchor, title, settings)
        if window._popup and window._popup.anchor == anchor then closePopup(); return end
        closePopup()
        local unit = scale.Scale
        settings = settings or {}
        local widthUnits = math.max(250, referenceTextWidth(title or "") + 60)
        for _, d in ipairs(settings) do
            local kind = d.Type or "Toggle"
            if kind == "Slider" then
                widthUnits = math.max(widthUnits, referenceTextWidth(d.Name or "") + 200)
            elseif kind == "Combo" or kind == "Multi" then
                local pills = 24
                for _, option in ipairs(d.Options or {}) do pills = pills + (referenceTextWidth(tostring(option)) + 29) end
                widthUnits = math.max(widthUnits, pills)
            else
                local extra = 117
                if d.Icon then extra = extra + 24 end
                if kind == "Color" or typeof(d.Color) == "Color3" then extra = extra + 26 end
                widthUnits = math.max(widthUnits, referenceTextWidth(d.Name or "") + extra)
            end
        end
        widthUnits = math.min(310, widthUnits)
        local width, height = math.floor(widthUnits * unit), 60 * unit
        local frame = create("CanvasGroup", { Name = "SettingsPopup", Size = UDim2.fromOffset(width, height),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(frame, 12 * unit)
        local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
        local titleLabel = label(frame, title or "", UDim2.fromOffset(width - 24 * unit, 18 * unit), theme.text)
        titleLabel.Position = UDim2.fromOffset(12 * unit, 12 * unit); titleLabel.TextSize = fontPixels(15) * unit
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        local endY = renderSettingsBody(frame, settings, unit, width - 20 * unit, 40 * unit)
        height = math.max(height, endY + 12 * unit)
        frame.Size = UDim2.fromOffset(width, height)
        local popup = { anchor = anchor, placement = "below", gap = 5 * unit, referenceFit = true, kind = "Settings", connections = {} }
        popup.frame, popup.width, popup.height = frame, width, height
        window._popup = popup
        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
        track(anchor:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
        track(anchor:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
        updatePopupPosition(popup)
        animatePopup(frame)
    end
    local function openColorClipboard(anchor, item)
        if window._popup and window._popup.anchor == anchor then closePopup(); return end
        closePopup()
        local unit = scale.Scale
        local width, itemH, gap = 100 * unit, 26 * unit, 5 * unit
        local height = 2 * itemH + 3 * gap
        local frame = create("CanvasGroup", { Name = "ColorClipboardPopup", Size = UDim2.fromOffset(width, height),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(frame, 8 * unit)
        local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
        local function toHex()
            local c = item:GetColor()
            return string.format("#%02X%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5),
                math.floor(c.B * 255 + 0.5), math.floor((item.GetAlpha and item:GetAlpha() or 1) * 255 + 0.5))
        end
        local function fromHex(text)
            local hex = tostring(text or ""):gsub("#", ""):gsub("%s", "")
            if #hex == 6 then hex = hex .. "FF" end
            if #hex ~= 8 or not hex:match("^%x+$") then return nil end
            return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)),
                tonumber(hex:sub(7, 8), 16) / 255
        end
        local copy = button(frame, "Copy", UDim2.fromOffset(width - 2 * gap, itemH), theme.control)
        copy.Name = "ColorClipboardCopy"; copy.Position = UDim2.fromOffset(gap, gap); copy.TextSize = fontPixels(13) * unit
        local paste = button(frame, "Paste", UDim2.fromOffset(width - 2 * gap, itemH), theme.control)
        paste.Name = "ColorClipboardPaste"; paste.Position = UDim2.fromOffset(gap, 2 * gap + itemH); paste.TextSize = fontPixels(13) * unit
        bind(window, copy.MouseButton1Click, function()
            window._colorClipboard = toHex()
            if type(setclipboard) == "function" then pcall(setclipboard, window._colorClipboard) end
            closePopup()
        end)
        bind(window, paste.MouseButton1Click, function()
            local text = window._colorClipboard
            if type(getclipboard) == "function" then
                local ok, clip = pcall(getclipboard)
                if ok and type(clip) == "string" and clip ~= "" then text = clip end
            end
            local color, alpha = fromHex(text)
            if color then
                item:SetColor(color)
                if alpha and item.SetAlpha then item:SetAlpha(alpha) end
            end
            closePopup()
        end)
        local popup = { anchor = anchor, placement = "below", gap = 5 * unit, referenceFit = true, kind = "ColorClipboard", connections = {} }
        popup.frame, popup.width, popup.height = frame, width, height
        window._popup = popup
        table.insert(popup.connections, anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() updatePopupPosition(popup) end))
        updatePopupPosition(popup)
        animatePopup(frame)
    end
    openColorPicker = function(anchor, getColor, setColor, getAlpha, setAlpha, presetColors, settings)
        if window._popup and window._popup.anchor == anchor then closePopup(); return end
        closePopup()
        local unit = scale.Scale * 0.75
        local popup = { anchor = anchor, width = 283 * unit, height = 288 * unit, placement = "below", gap = 5 * scale.Scale, referenceFit = true, connections = {} }
        popup.frame = create("CanvasGroup", { Name = "ColorPickerPopup", Size = UDim2.fromOffset(popup.width, popup.height),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(popup.frame, 15 * unit)
        local outline = stroke(popup.frame, Color3.fromRGB(60, 60, 60)); outline.Transparency = 0.765
        window._popup = popup
        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
        local function offset(x, y) return UDim2.fromOffset(x * unit, y * unit) end
        local function gradient(parent, properties) return create("UIGradient", properties, parent) end
        local color = getColor()
        local h, sat, val = color:ToHSV()
        local alpha = getAlpha()
        local format = "HEX"
        local function tile(name, x, y, w, hgt)
            local obj = create("TextButton", { Name = name, Text = "", AutoButtonColor = false,
                Position = offset(x, y), Size = offset(w, hgt), BackgroundColor3 = theme.control, BorderSizePixel = 0 }, popup.frame)
            return obj
        end
        local sv = tile("SaturationValue", 10, 10, 245, 245)
        sv.ClipsDescendants = true; corner(sv, 8 * unit)
        local white = create("Frame", { Name = "SVWhite", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, sv)
        corner(white, 8 * unit)
        gradient(white, { Transparency = NumberSequence.new(0, 1) })
        local black = create("Frame", { Name = "SVBlack", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0 }, sv)
        corner(black, 8 * unit)
        gradient(black, { Rotation = 90, Transparency = NumberSequence.new(1, 0) })
        local svMarker = create("Frame", { Name = "SVMarker", AnchorPoint = Vector2.new(0.5, 0.5),
            Size = offset(16, 16), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 2 }, popup.frame)
        corner(svMarker, 8 * unit)
        local svMarkerColor = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = offset(12, 12), BorderSizePixel = 0, ZIndex = 3 }, svMarker)
        corner(svMarkerColor, 6 * unit)
        local hue = tile("HueBar", 265, 10, 8, 245); corner(hue, 4 * unit)
        -- UIGradient multiplies its colours by the parent's BackgroundColor3.
        -- A dark control background makes the entire hue spectrum look dim.
        hue.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        gradient(hue, { Rotation = 90, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
        }) })
        local hueMarker = create("Frame", { Name = "HueMarker", AnchorPoint = Vector2.new(0.5, 0.5),
            Size = offset(20, 12), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 2 }, popup.frame)
        corner(hueMarker, 8 * unit)
        local hueMarkerColor = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = offset(14, 6), BorderSizePixel = 0, ZIndex = 3 }, hueMarker)
        corner(hueMarkerColor, 8 * unit)
        local opacity = tile("OpacityBar", 10, 267, 245, 8)
        opacity.BackgroundColor3 = Color3.fromRGB(110, 110, 110); opacity.ClipsDescendants = true; corner(opacity, 4 * unit)
        for i = 0, 61 do
            for j = 0, 1 do
                create("Frame", { Position = offset(i * 4, j * 4), Size = offset(4, 4),
                    BackgroundColor3 = (i + j) % 2 == 0 and Color3.fromRGB(224, 224, 224) or Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, opacity)
            end
        end
        local alphaColor = create("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, opacity)
        gradient(alphaColor, { Transparency = NumberSequence.new(1, 0) })
        local opacityMarker = create("Frame", { Name = "OpacityMarker", AnchorPoint = Vector2.new(0.5, 0.5),
            Size = offset(14, 14), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 2 }, popup.frame)
        corner(opacityMarker, 7 * unit)
        if settings and #settings > 0 then
            create("Frame", { Position = offset(10, 282), Size = offset(245, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, popup.frame)
            local endY = renderSettingsBody(popup.frame, settings, unit, 263, 290 * unit)
            popup.height = math.max(popup.height, endY + 10 * unit)
            popup.frame.Size = UDim2.fromOffset(popup.width, popup.height)
        end
        local markerTweens, markerTargets = {}, {}
        local function moveMarker(key, marker, x, y)
            local previous = markerTargets[key]
            if previous and previous.x == x and previous.y == y then return end
            markerTargets[key] = { x = x, y = y }
            if markerTweens[key] then markerTweens[key]:Cancel(); markerTweens[key] = nil end
            local position = offset(x, y)
            if not previous then
                marker.Position = position
            else
                local motion = TweenService:Create(marker, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position })
                markerTweens[key] = motion
                motion:Play()
            end
        end
        local function refresh()
            if window._popup ~= popup then return end
            local nextColor = getColor()
            local nh, ns, nv = nextColor:ToHSV()
            if ns > 0.00001 then h = nh end
            sat, val, color, alpha = ns, nv, nextColor, getAlpha()
            sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1); alphaColor.BackgroundColor3 = color
            svMarkerColor.BackgroundColor3 = color; hueMarkerColor.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            moveMarker("sv", svMarker, 10 + math.clamp(245 * sat, 2, 243), 10 + math.clamp(245 * (1 - val), 2, 243))
            moveMarker("hue", hueMarker, 269, 10 + 245 * h)
            moveMarker("alpha", opacityMarker, 10 + math.clamp(245 * alpha, 2, 243), 271)
        end
        popup.refresh = refresh
        local dragging, dragKind
        local function updateFromInput(input)
            if not dragging or not input.Position then return end
            local target = dragKind == "SV" and sv or (dragKind == "Hue" and hue or opacity)
            local p, size = target.AbsolutePosition, target.AbsoluteSize
            if size.X <= 0 or size.Y <= 0 then return end
            local x = math.clamp((input.Position.X - p.X) / size.X, 0, 1)
            if dragKind == "SV" then
                sat, val = x, 1 - math.clamp((input.Position.Y - p.Y) / size.Y, 0, 1)
                setColor(Color3.fromHSV(h, sat, val))
            elseif dragKind == "Hue" then
                h = math.min(math.clamp((input.Position.Y - p.Y) / size.Y, 0, 1), 0.9999)
                setColor(Color3.fromHSV(h, sat, val))
            else setAlpha(x) end
            refresh()
        end
        for _, entry in ipairs({ { sv, "SV" }, { hue, "Hue" }, { opacity, "Alpha" } }) do
            track(entry[1].InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, dragKind = input, entry[2]; updateFromInput(input)
                end
            end)
        end
        track(UserInputService.InputChanged, function(input)
            if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement) then updateFromInput(input) end
        end)
        track(UserInputService.InputEnded, function(input)
            if input == dragging then updateFromInput(input); dragging = nil end
        end)
        popup.cleanup = function()
            for _, motion in pairs(markerTweens) do motion:Cancel() end
        end
        track(anchor:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
        track(anchor:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
        updatePopupPosition(popup)
        refresh()
        animatePopup(popup.frame)
    end

    -- Shared world/preset description tooltip: 300ms hover, 200ms cubic-out.
    local tooltipRevision = 0
    local function positionTooltip(tip)
        local pos, size = tip.anchor.AbsolutePosition, tip.anchor.AbsoluteSize
        local origin, layerSize = popupLayer.AbsolutePosition, popupLayer.AbsoluteSize
        local x = pos.X - origin.X + size.X + 15 * scale.Scale
        local y = pos.Y - origin.Y + (size.Y - tip.height) * 0.5
        tip.frame.Position = UDim2.fromOffset(math.clamp(x, 3, math.max(3, layerSize.X - tip.width - 3)),
            math.clamp(y, 3, math.max(3, layerSize.Y - tip.height - 3)))
    end
    function window:_hideTooltip(immediate)
        tooltipRevision = tooltipRevision + 1
        local tip = self._tooltip
        self._tooltip = nil
        if not tip then return end
        if tip.tween then tip.tween:Cancel() end
        if immediate or self._destroyed then tip.frame:Destroy(); return end
        local fade = TweenService:Create(tip.frame, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { GroupTransparency = 1 })
        local connection
        connection = fade.Completed:Connect(function() connection:Disconnect(); tip.frame:Destroy() end)
        fade:Play()
    end
    function window:_beginTooltip(anchor, title, description)
        self:_hideTooltip(true)
        local revision = tooltipRevision
        task.delay(0.3, function()
            if self._destroyed or revision ~= tooltipRevision or not gui.Enabled or self._popup then return end
            local unit = scale.Scale
            local limit = math.max(80 * unit, math.min(20 * reference.fontHeight * unit, popupLayer.AbsoluteSize.X - 26 * unit))
            local width, lines = 0, 1
            local ok, measured = pcall(function()
                return game:GetService("TextService"):GetTextSize(description, 13 * unit, Enum.Font.Roboto, Vector2.new(limit, 10000))
            end)
            if ok and measured then width = measured.X; lines = math.max(1, math.ceil(measured.Y / (reference.fontHeight * unit)))
            else width = math.min(limit, #description * 7 * unit); lines = math.max(1, math.ceil(#description * 7 * unit / limit)) end
            width = math.min(math.max(width, math.min(limit, #title * 8 * unit)) + 20 * unit, math.max(80 * unit, popupLayer.AbsoluteSize.X - 6 * unit))
            local height = math.min((30 + reference.fontHeight * (1 + lines)) * unit, math.max(40 * unit, popupLayer.AbsoluteSize.Y - 6 * unit))
            local frame = create("CanvasGroup", { Name = "DescriptionTooltip", Size = UDim2.fromOffset(width, height),
                BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0,
                GroupTransparency = 1, BorderSizePixel = 0 }, popupLayer)
            corner(frame, 10 * unit); local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
            local heading = label(frame, title, UDim2.new(1, -20 * unit, 0, reference.fontHeight * unit), theme.text)
            heading.Position = UDim2.fromOffset(10 * unit, 10 * unit); heading.FontFace = semiboldFont; heading.TextSize = 13 * unit
            local body = label(frame, description, UDim2.new(1, -20 * unit, 0, reference.fontHeight * lines * unit), theme.muted)
            body.Position = UDim2.fromOffset(10 * unit, (20 + reference.fontHeight) * unit)
            body.TextSize = 13 * unit; body.TextWrapped = true; body.TextYAlignment = Enum.TextYAlignment.Top
            local tip = { frame = frame, anchor = anchor, width = width, height = height }
            self._tooltip = tip; positionTooltip(tip)
            tip.tween = TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { GroupTransparency = 0 })
            tip.tween:Play()
        end)
    end
    bind(window, RunService.RenderStepped, function()
        local tip = window._tooltip
        if tip then
            if not gui.Enabled or window._popup then window:_hideTooltip(true)
            else positionTooltip(tip) end
        end
    end)

    -- Compact target editor. It uses the same target/value model as the
    -- reference keybind editor; unsupported game-specific targets are absent.
    function window:OpenBindingEditor(flag, anchor)
        local field = self._configFields[flag]
        if not field or not field.notify or self._destroyed then return false end
        anchor = anchor or root
        closePopup(); resetBindings(false)
        local unit, selected = scale.Scale, 1
        local popup = { anchor = anchor, width = 250 * unit, height = 205 * unit,
            placement = "below", gap = 5 * unit, kind = "BindingEditor", connections = {} }
        popup.frame = create("CanvasGroup", { Name = "BindingEditor", Size = UDim2.fromOffset(popup.width, popup.height),
            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
        corner(popup.frame, 15 * unit); local edge = stroke(popup.frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
        self._popup = popup
        popup.cleanup = function()
            if window._capturingBinding then window._capturingBinding = nil; window._capturingKey = false end
        end
        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
        track(anchor:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
        track(anchor:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
        local title = label(popup.frame, "Keybinds · " .. flag, UDim2.fromOffset(178 * unit, 25 * unit), theme.text)
        title.Position = UDim2.fromOffset(10 * unit, 7 * unit); title.TextSize = 14 * unit; title.FontFace = semiboldFont
        local add = button(popup.frame, "+", UDim2.fromOffset(28 * unit, 25 * unit), theme.control)
        add.Name = "BindingAdd"; add.Position = UDim2.fromOffset(212 * unit, 7 * unit)
        local previous = button(popup.frame, "‹", UDim2.fromOffset(27 * unit, 27 * unit), theme.control)
        previous.Name = "BindingPrevious"; previous.Position = UDim2.fromOffset(10 * unit, 37 * unit)
        local counter = label(popup.frame, "", UDim2.fromOffset(145 * unit, 27 * unit), theme.muted)
        counter.Name = "BindingCounter"; counter.Position = UDim2.fromOffset(42 * unit, 37 * unit); counter.TextXAlignment = Enum.TextXAlignment.Center; counter.TextSize = 14 * unit
        local nextButton = button(popup.frame, "›", UDim2.fromOffset(27 * unit, 27 * unit), theme.control)
        nextButton.Name = "BindingNext"; nextButton.Position = UDim2.fromOffset(190 * unit, 37 * unit)
        local remove = button(popup.frame, "×", UDim2.fromOffset(20 * unit, 27 * unit), theme.control)
        remove.Name = "BindingRemove"; remove.Position = UDim2.fromOffset(220 * unit, 37 * unit)
        local function rowLabel(text, y)
            local labelObject = label(popup.frame, text, UDim2.fromOffset(60 * unit, 28 * unit), theme.muted)
            labelObject.Position = UDim2.fromOffset(10 * unit, y * unit); labelObject.TextSize = 14 * unit
        end
        rowLabel("Key", 73); rowLabel("Mode", 108); rowLabel("Value", 143)
        local key = button(popup.frame, "None", UDim2.fromOffset(165 * unit, 28 * unit), theme.control)
        key.Name = "BindingKey"; key.Position = UDim2.fromOffset(75 * unit, 73 * unit); key.TextSize = 14 * unit
        local mode = button(popup.frame, "Toggle", UDim2.fromOffset(165 * unit, 28 * unit), theme.control)
        mode.Name = "BindingMode"; mode.Position = UDim2.fromOffset(75 * unit, 108 * unit); mode.TextSize = 14 * unit
        local value = create("TextBox", { Name = "BindingValue", Position = UDim2.fromOffset(75 * unit, 143 * unit),
            Size = UDim2.fromOffset(165 * unit, 28 * unit), BackgroundColor3 = theme.control, BorderSizePixel = 0,
            TextColor3 = theme.text, TextSize = 14 * unit, Text = "", ClearTextOnFocus = false }, popup.frame)
        corner(value, 5 * unit)
        local hint = label(popup.frame, "Esc clears the key", UDim2.fromOffset(230 * unit, 20 * unit), theme.dim)
        hint.Position = UDim2.fromOffset(10 * unit, 179 * unit); hint.TextSize = 12 * unit
        local function current()
            local bindings = window:GetBindings(flag)
            selected = math.clamp(selected, 1, math.max(1, #bindings))
            return bindings[selected], #bindings
        end
        local function format(v)
            local kind = typeof(v)
            if v == nil then return "" end
            if kind == "Color3" then
                return string.format("#%02X%02X%02X", math.floor(v.R * 255 + .5), math.floor(v.G * 255 + .5), math.floor(v.B * 255 + .5))
            end
            if kind == "EnumItem" then return v.Name end
            if kind == "table" then local parts = {}; for _, item in ipairs(v) do table.insert(parts, tostring(item)) end; return table.concat(parts, ", ") end
            return tostring(v)
        end
        function popup.refresh()
            if window._popup ~= popup then return end
            local binding, count = current()
            counter.Text = count == 0 and "No bindings" or (tostring(selected) .. " / " .. tostring(count))
            key.Text = binding and (window._capturingBinding == binding and "..." or inputName(binding:GetKey())) or "—"
            mode.Text = binding and binding:GetMode() or "—"
            value.Text = binding and format(binding:GetValue()) or ""
            key.Active, mode.Active, value.Active, remove.Active = binding ~= nil, binding ~= nil, binding ~= nil, binding ~= nil
        end
        track(add.MouseButton1Click, function()
            local bindings = window:GetBindings(flag)
            for i, binding in ipairs(bindings) do
                if binding:GetKey() == Enum.KeyCode.Unknown then selected = i; popup.refresh(); return end
            end
            if #window._bindings >= 128 then hint.Text = "Keybind limit: 128"; return end
            window:CreateBinding({ Target = flag })
            selected = #window:GetBindings(flag); popup.refresh()
        end)
        track(previous.MouseButton1Click, function() selected = selected - 1; popup.refresh() end)
        track(nextButton.MouseButton1Click, function() selected = selected + 1; popup.refresh() end)
        track(remove.MouseButton1Click, function()
            local binding = current(); if binding then binding:Destroy(); popup.refresh() end
        end)
        track(key.MouseButton1Click, function()
            local binding = current(); if not binding or window._capturingKey then return end
            resetBindings(false); window._capturingBinding = binding; window._capturingKey = true; popup.refresh()
        end)
        track(mode.MouseButton1Click, function()
            local binding = current(); if binding then binding:SetMode(binding:GetMode() == "Hold" and "Toggle" or "Hold"); popup.refresh() end
        end)
        track(value.FocusLost, function()
            local binding = current(); if not binding then return end
            local text, before = value.Text, binding:GetValue()
            local kind, parsed = typeof(before), nil
            if field.choices then
                local choices = field.choices()
                local function lookup(labelText)
                    for _, choice in ipairs(choices) do if tostring(choice) == labelText then return choice end end
                end
                if field.multiple then
                    parsed = {}
                    for token in (text .. ","):gmatch("(.-),") do
                        token = token:match("^%s*(.-)%s*$")
                        if token ~= "" then
                            local choice = lookup(token)
                            if choice == nil then parsed = nil; break end
                            table.insert(parsed, choice)
                        end
                    end
                else parsed = lookup(text) end
            elseif kind == "boolean" then
                if text:lower() == "true" then parsed = true elseif text:lower() == "false" then parsed = false end
            elseif kind == "number" then parsed = tonumber(text)
            elseif kind == "string" then parsed = text
            elseif kind == "Color3" then
                local hex = text:gsub("^#", "")
                if #hex == 6 and hex:match("^%x+$") then parsed = Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)) end
            elseif kind == "EnumItem" then
                local ok, result = pcall(function() return Enum.KeyCode[text] end); if ok then parsed = result end
            end
            local validNil = field.choices and not field.multiple and text == ""
            if (parsed == nil and not validNil) or not binding:SetValue(parsed) then hint.Text = "Invalid value" else hint.Text = "Esc clears the key" end
            popup.refresh()
        end)
        popup.refresh(); updatePopupPosition(popup)
        animatePopup(popup.frame)
        return true
    end

    function window:CreateTab(tabOptions)
        tabOptions = tabOptions or {}
        local parentTab = tabOptions.Parent
        assert(parentTab == nil or (parentTab._window == self and parentTab._parent == nil), "Parent must be a top-level tab in this window")
        local tab = { _window = self, Name = tabOptions.Name or "Tab", _sections = {}, _children = {}, _parent = parentTab, _expanded = false }
        assert(parentTab == nil or tabOptions.Category == nil, "Subtabs cannot introduce a category")
        if tabOptions.Category then
            window._navOrder = (window._navOrder or 0) + 10000
            if window._hasNavCategory then
                local spacer = create("Frame", { Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1 }, nav)
                spacer.LayoutOrder = window._navOrder - 1
            end
            window._hasNavCategory = true
            local category = label(nav, tostring(tabOptions.Category), UDim2.new(1, -10, 0, 10), theme.dim)
            category.LayoutOrder = window._navOrder
            category.TextSize = fontPixels(10); category.TextColor3 = Color3.fromRGB(92, 94, 102); padding(category, 0, 0, 0, 10)
        end
        local navSlot = create("Frame", { Name = "TabSlot", Size = UDim2.new(1, 0, 0, (parentTab and not parentTab._expanded) and 0 or reference.navRow), BackgroundTransparency = 1,
            ClipsDescendants = true, Visible = parentTab == nil or parentTab._expanded }, nav)
        if parentTab then
            assert(#parentTab._children < 9999, "Too many subtabs")
            navSlot.LayoutOrder = parentTab._navSlot.LayoutOrder + #parentTab._children + 1
        else
            window._navOrder = (window._navOrder or 0) + 10000
            navSlot.LayoutOrder = window._navOrder
        end
        local navButton = button(navSlot, "", UDim2.new(1, parentTab and -15 or 0, 1, 0), Color3.fromRGB(77, 77, 87))
        if parentTab then navButton.Position = UDim2.fromOffset(15, 0) end
        navButton.BackgroundTransparency = 1; navButton:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 6)
        local requestedIcon = tabOptions.Icon
        if not icons[requestedIcon] and not referenceGlyphs[requestedIcon] and not (type(requestedIcon) == "string" and (requestedIcon:match("^rbxassetid://%d+$") or requestedIcon:match("^rbxthumb://"))) and type(requestedIcon) ~= "number" then
            requestedIcon = defaultTabIcons[string.lower(tab.Name)] or "circle-dot"
        end
        local navIcon = icon(navButton, requestedIcon, UDim2.fromOffset(15, 15), theme.text)
        navIcon.Name = "NavigationIcon"
        navIcon.Position = UDim2.new(0, 10, 0.5, -7); navIcon.ImageTransparency = 0.4
        local navText = label(navButton, tab.Name, UDim2.new(1, -43, 1, 0), theme.text)
        navText.Position = UDim2.fromOffset(35, 0); navText.TextSize = fontPixels(13, "medium"); navText.FontFace = mediumFont; navText.TextTransparency = 0.4
        if parentTab and not parentTab._expanded then navText.TextTransparency = 1; navIcon.ImageTransparency = 1 end
        local page = create("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false,
            BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = theme.dim, CanvasSize = UDim2.new() }, pages)
        bind(window, page:GetPropertyChangedSignal("CanvasPosition"), closePopup)
        local columns, layouts = {}, {}
        for i = 1, 3 do
            -- Keep equal side margins while leaving more room between cards.
            -- The Players preview uses its own layout and is not shifted.
            local x = i == 1 and 15 or (i == 2 and (15 + reference.groupWidth + reference.columnGap) or (reference.preview.x - reference.sidebar))
            local y = i == 3 and (reference.preview.toolbarY - reference.header) or reference.groupTop
            local width = i == 3 and (reference.preview.childWidth + 2) or reference.groupWidth
            local column = create("Frame", { Position = UDim2.fromOffset(x, y),
                Size = UDim2.new(0, width, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, page)
            columns[i] = column; layouts[i] = list(column, reference.groupGap)
        end
        local function updateCanvas()
            page.CanvasSize = UDim2.fromOffset(0, math.max(layouts[1].AbsoluteContentSize.Y, layouts[2].AbsoluteContentSize.Y, layouts[3].AbsoluteContentSize.Y) + 30)
        end
        for _, layout in ipairs(layouts) do bind(window, layout:GetPropertyChangedSignal("AbsoluteContentSize"), updateCanvas) end
        updateCanvas()
        tab._page, tab._button, tab._navText, tab._navIcon, tab._navSlot = page, navButton, navText, navIcon, navSlot
        if parentTab then table.insert(parentTab._children, tab) end
        function tab:SetExpanded(expanded)
            expanded = not not expanded
            if self._expanded == expanded then return end
            self._expanded = expanded
            self._expandRevision = (self._expandRevision or 0) + 1
            local revision = self._expandRevision
            local info = TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
            for _, child in ipairs(self._children) do
                local targetChild = child
                targetChild._navSlot.Visible = true
                local motion = TweenService:Create(targetChild._navSlot, info, { Size = UDim2.new(1, 0, 0, expanded and reference.navRow or 0) })
                local connection
                connection = motion.Completed:Connect(function()
                    connection:Disconnect()
                    if not window._destroyed and self._expandRevision == revision then
                        targetChild._navSlot.Visible = self._expanded
                        updateNav()
                    end
                end)
                local opacity = expanded and (targetChild == window._selectedTab and 0 or 0.4) or 1
                TweenService:Create(targetChild._navText, info, { TextTransparency = opacity }):Play()
                TweenService:Create(targetChild._navIcon, info, { ImageTransparency = opacity }):Play()
                motion:Play()
            end
            updateNav()
        end
        function tab:Select()
            closePopup()
            if window._hideTooltip then window:_hideTooltip(true) end
            if self._parent then self._parent:SetExpanded(true) end
            local wasSelected = window._selectedTab == self
            window._selectedTab = self
            for _, other in ipairs(window._tabs) do
                local selected = other == self
                local info = TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
                TweenService:Create(other._button, info, { BackgroundTransparency = selected and 0.32 or 1 }):Play()
                local opacity = (other._parent and not other._parent._expanded) and 1 or (selected and 0 or 0.4)
                TweenService:Create(other._navText, info, { TextColor3 = selected and Color3.fromRGB(242, 242, 242) or theme.text, TextTransparency = opacity }):Play()
                TweenService:Create(other._navIcon, info, { ImageColor3 = selected and accent or theme.text, ImageTransparency = opacity }):Play()
            end
            if wasSelected then return end
            window._pageRevision = (window._pageRevision or 0) + 1
            local revision = window._pageRevision
            if window._pageTweenConnection then window._pageTweenConnection:Disconnect(); window._pageTweenConnection = nil end
            if window._pageTween then window._pageTween:Cancel(); window._pageTween = nil end
            local function showSelected()
                if window._destroyed or window._pageRevision ~= revision then return end
                for _, other in ipairs(window._tabs) do other._page.Visible = other == self end
                window._displayedTab = self
            end
            if not window._displayedTab then
                showSelected(); pages.GroupTransparency = 0; pages.Position = UDim2.fromOffset(170, 55)
                return
            end
            local info = TweenInfo.new(0.15, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
            if window._displayedTab == self then
                showSelected()
                local reverse = TweenService:Create(pages, info, { GroupTransparency = 0, Position = UDim2.fromOffset(170, 55) })
                window._pageTween = reverse
                window._pageTweenConnection = reverse.Completed:Connect(function()
                    if window._destroyed or window._pageRevision ~= revision then return end
                    if window._pageTweenConnection then window._pageTweenConnection:Disconnect(); window._pageTweenConnection = nil end
                    window._pageTween = nil
                end)
                reverse:Play()
                return
            end
            local outgoing = TweenService:Create(pages, info, { GroupTransparency = 1, Position = UDim2.fromOffset(170, 65) })
            window._pageTween = outgoing
            window._pageTweenConnection = outgoing.Completed:Connect(function()
                if window._destroyed or window._pageRevision ~= revision then return end
                if window._pageTweenConnection then window._pageTweenConnection:Disconnect(); window._pageTweenConnection = nil end
                showSelected()
                local incoming = TweenService:Create(pages, info, { GroupTransparency = 0, Position = UDim2.fromOffset(170, 55) })
                window._pageTween = incoming
                window._pageTweenConnection = incoming.Completed:Connect(function()
                    if window._destroyed or window._pageRevision ~= revision then return end
                    if window._pageTweenConnection then window._pageTweenConnection:Disconnect(); window._pageTweenConnection = nil end
                    window._pageTween = nil
                end)
                incoming:Play()
            end)
            outgoing:Play()
        end
        bind(window, navButton.MouseButton1Click, function()
            if #tab._children > 0 then
                tab:SetExpanded(not tab._expanded)
                if tab._expanded then tab._children[1]:Select()
                elseif window._selectedTab and window._selectedTab._parent == tab then tab:Select() end
            else tab:Select() end
        end)
        bind(window, navButton.MouseEnter, function()
            if window._selectedTab ~= tab then TweenService:Create(navButton, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.41 }):Play() end
        end)
        bind(window, navButton.MouseLeave, function()
            if window._selectedTab ~= tab then TweenService:Create(navButton, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play() end
        end)
        table.insert(window._tabs, tab)
        if #window._tabs == 1 then tab:Select() end

        function tab:CreateSubTab(subOptions)
            assert(not self._parent, "Only one level of subtabs is supported")
            local copy = {}
            for key, value in pairs(subOptions or {}) do copy[key] = value end
            copy.Parent = self
            return window:CreateTab(copy)
        end

        -- Character preview for interface layouts. It is a private clone in a
        -- ViewportFrame; the player's real character is never reparented.
        function tab:Model3D(previewOptions)
            previewOptions = previewOptions or {}
            local side = previewOptions.Side
            local column = columns[(side == "Left" or side == "left" or side == 1) and 1 or 3]
            local holder = create("Frame", { Name = "CharacterPreview", Size = UDim2.new(1, -2, 0, previewOptions.Height or 474), BackgroundTransparency = 1 }, column)
            local heading = label(holder, previewOptions.Title or "Enemies", UDim2.fromOffset(83, 24), accent)
            heading.Position = UDim2.new(0.5, -75, 0, 0); heading.TextSize = fontPixels(13, "medium"); heading.FontFace = mediumFont
            padding(heading, 0, 3, 0, 22)
            heading.BackgroundTransparency = 0.25; heading.BackgroundColor3 = Color3.fromRGB(35, 37, 39); corner(heading, 5)
            local headingIcon = icon(holder, "user", UDim2.fromOffset(13, 13), accent)
            headingIcon.Position = UDim2.new(0.5, -70, 0, 5)
            -- Reference toolbar decorations; these are not game features.
            local teammateIcon = icon(holder, "preview-teammate", UDim2.fromOffset(14, 14), theme.text)
            teammateIcon.Position = UDim2.new(0.5, 16, 0, 5)
            create("Frame", { Position = UDim2.new(0.5, 39, 0, 5), Size = UDim2.fromOffset(1, 14), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, holder)
            local configureIcon = icon(holder, "settings", UDim2.fromOffset(14, 14), theme.text)
            configureIcon.Position = UDim2.new(0.5, 48, 0, 5)
            local expandIcon = icon(holder, "preview-universal", UDim2.fromOffset(14, 14), theme.text)
            expandIcon.Position = UDim2.new(0.5, 72, 0, 5)
            local scene = create("ViewportFrame", { Name = "Viewport", Position = UDim2.new(0, 50, 0, 90),
                Size = UDim2.new(1, -95, 1, -130), BackgroundTransparency = 1, BorderSizePixel = 0,
                Ambient = Color3.fromRGB(185, 185, 195), LightColor = Color3.fromRGB(255, 255, 255),
                LightDirection = Vector3.new(-1, -1, -1) }, holder)
            local world = create("WorldModel", {}, scene)
            local camera = create("Camera", { FieldOfView = 35 }, scene)
            scene.CurrentCamera = camera
            local placeholder = label(holder, "Waiting for character...", UDim2.new(1, -40, 0, 30), theme.muted)
            placeholder.Position = UDim2.new(0, 15, 0.5, -15); placeholder.TextXAlignment = Enum.TextXAlignment.Center
            placeholder.TextSize = 11
            local espMode = previewOptions.ESPBox or previewOptions.ESP
            local modelArg = previewOptions.Model
            local defaultName = (type(modelArg) == "string" and modelArg) or (modelArg and modelArg.Name) or (Players.LocalPlayer and Players.LocalPlayer.Name) or "Player"
            local name = label(holder, previewOptions.Name or defaultName, UDim2.new(1, -90, 0, 16), theme.text)
            name.Position = UDim2.new(0, 50, 0, espMode and 46 or 40); name.TextXAlignment = Enum.TextXAlignment.Center; name.TextSize = 11
            name.FontFace = espLabelFont
            local status = label(holder, previewOptions.Status or "100 HP", UDim2.new(1, -90, 0, 14), accent)
            status.Position = UDim2.new(0, 50, 0, 27); status.TextXAlignment = Enum.TextXAlignment.Center; status.TextSize = 10
            status.FontFace = espLabelFont
            local details = label(holder, previewOptions.Details or "HK\nARMOR\nSCOPED\nPING", UDim2.fromOffset(43, 72), theme.muted)
            details.Position = UDim2.new(1, -43, 0, 95); details.TextSize = 10; details.TextYAlignment = Enum.TextYAlignment.Top
            details.FontFace = espLabelFont
            if espMode then
                -- Decorative ESP geometry follows the preview bounds, not the
                -- character's varying accessories or camera framing.
                status.Visible = false; details.Visible = false
                local box = create("Frame", { Name = "ESPBox", Position = UDim2.fromOffset(reference.preview.boxX - reference.preview.x, reference.preview.boxY - reference.preview.toolbarY),
                    Size = UDim2.new(0, reference.preview.boxWidth, 1, reference.preview.boxHeight - 474), BackgroundTransparency = 1, BorderSizePixel = 0 }, holder)
                local outline = stroke(box, Color3.fromRGB(225, 225, 225)); outline.Transparency = 0.12
                local health = create("Frame", { Name = "HealthBar", Position = UDim2.new(0, -5, 0, 0),
                    Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Color3.fromRGB(15, 15, 15), BorderSizePixel = 0 }, box)
                create("Frame", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.fromRGB(232, 140, 92), BorderSizePixel = 0 }, health)
                local healthText = label(box, "50%", UDim2.fromOffset(24, 10), theme.text)
                healthText.Position = UDim2.new(0, -20, 0.5, -8); healthText.TextSize = 9; healthText.FontFace = espLabelFont
                local armor = create("Frame", { Name = "ArmorBar", Position = UDim2.new(0, 0, 1, 4),
                    Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(25, 25, 30), BorderSizePixel = 0 }, box)
                create("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = Color3.fromRGB(151, 170, 255), BorderSizePixel = 0 }, armor)
                local ammo = label(box, "50%\n50 M", UDim2.fromOffset(40, 18), theme.text)
                ammo.Position = UDim2.new(0.5, -20, 1, 3); ammo.TextSize = 9; ammo.TextXAlignment = Enum.TextXAlignment.Center
                ammo.FontFace = espLabelFont
            else
                -- Groupbox-style panel: a rounded bordered box with the model inside.
                local panel = create("Frame", { Name = "PreviewPanel", Position = UDim2.fromOffset(reference.preview.boxX - reference.preview.x, reference.preview.boxY - reference.preview.toolbarY),
                    Size = UDim2.new(0, reference.preview.boxWidth, 1, reference.preview.boxHeight - 474), BackgroundTransparency = 1, BorderSizePixel = 0 }, holder)
                corner(panel, 8)
                local panelOutline = stroke(panel, Color3.fromRGB(225, 225, 225)); panelOutline.Transparency = 0.45
                local bar = create("Frame", { Position = UDim2.new(0, 50, 0, 58), Size = UDim2.new(0, 2, 1, -80), BackgroundColor3 = Color3.fromRGB(34, 40, 57), BorderSizePixel = 0 }, holder)
                create("Frame", { Position = UDim2.fromScale(0, 0.08), Size = UDim2.fromScale(1, 0.78), BackgroundColor3 = Color3.fromRGB(155, 177, 255), BorderSizePixel = 0 }, bar)
            end
            local preview = { Frame = holder, Viewport = scene, _model = nil, _connections = {}, _destroyed = false }
            function preview:_fitModel()
                if self._destroyed or not self._model then return end
                pcall(function()
                    local bounds, size = self._model:GetBoundingBox()
                    local center = bounds.Position
                    local width, height = scene.AbsoluteSize.X, scene.AbsoluteSize.Y
                    -- A hidden or not-yet-laid-out page can initially report zero.
                    -- The AbsoluteSize listener refits once Roblox has laid it out.
                    local aspect = width > 0 and height > 0 and width / height or 199 / 344
                    local distance = math.max(size.Y, size.X / math.max(aspect, 0.1), size.Z) / (2 * math.tan(math.rad(camera.FieldOfView / 2))) * 1.10
                    local forward = self._model:GetPivot().LookVector
                    camera.CFrame = CFrame.lookAt(center + forward * distance, center)
                end)
            end
            table.insert(preview._connections, bind(window, scene:GetPropertyChangedSignal("AbsoluteSize"), function() preview:_fitModel() end))
            function preview:_stopAnimation()
                if self._animationTrack then
                    pcall(function() self._animationTrack:Stop(0); self._animationTrack:Destroy() end)
                    self._animationTrack = nil
                end
                if self._animation then self._animation:Destroy(); self._animation = nil end
            end
            function preview:_animateModel(clone, source, rootPart, connectedParts)
                if previewOptions.Animate == false or not rootPart then return end
                task.spawn(function()
                    local function current()
                        return not window._destroyed and not self._destroyed and self._model == clone
                    end
                    if not current() then return end
                    local ok, description = pcall(function()
                        local humanoid = source:FindFirstChildOfClass("Humanoid")
                        return humanoid and humanoid:GetAppliedDescription()
                    end)
                    if not ok then description = nil end
                    if not current() then
                        if description then pcall(function() description:Destroy() end) end
                        return
                    end
                    local candidates = {}
                    local haveEmote, equipped, emotes = pcall(function()
                        if description then return description:GetEquippedEmotes(), description:GetEmotes() end
                    end)
                    if haveEmote and type(equipped) == "table" and type(emotes) == "table" then
                        local first
                        for _, item in ipairs(equipped) do
                            if type(item) == "table" and type(item.Name) == "string" and emotes[item.Name]
                                and (not first or (tonumber(item.Slot) or math.huge) < (tonumber(first.Slot) or math.huge)) then first = item end
                        end
                        if first then
                            local ids = emotes[first.Name]
                            local id = tonumber(type(ids) == "table" and ids[1] or ids)
                            if id and id > 0 then table.insert(candidates, { id = id, emote = true }) end
                        end
                    end
                    local idleOk, idle = pcall(function() return description and tonumber(description.IdleAnimation) end)
                    if idleOk and idle and idle > 0 then table.insert(candidates, { id = idle, emote = false }) end
                    -- Default rigs often have IdleAnimation = 0. Reuse the
                    -- character's actual idle clip instead of guessing an ID.
                    local defaultOk, defaultIdle = pcall(function()
                        local animate = source:FindFirstChild("Animate")
                        local folder = animate and animate:FindFirstChild("idle")
                        local clip = folder and (folder:FindFirstChild("Animation1") or folder:FindFirstChildOfClass("Animation"))
                        return clip and tonumber(tostring(clip.AnimationId):match("%d+"))
                    end)
                    if defaultOk and defaultIdle and defaultIdle > 0 and defaultIdle ~= idle then
                        table.insert(candidates, { id = defaultIdle, emote = false })
                    end
                    if description then pcall(function() description:Destroy() end) end
                    if not current() or #candidates == 0 then return end
                    local humanoid = clone:FindFirstChildOfClass("Humanoid")
                    if not humanoid then return end
                    local animator = create("Animator", {}, humanoid)
                    for _, candidate in ipairs(candidates) do
                        if not current() then break end
                        local animation = create("Animation", { AnimationId = "rbxassetid://" .. tostring(math.floor(candidate.id)) }, clone)
                        local loaded, track = pcall(function() return animator:LoadAnimation(animation) end)
                        if loaded and track and current() then
                            for _, part in ipairs(connectedParts) do if part ~= rootPart then part.Anchored = false end end
                            local played = pcall(function()
                                track.Priority = candidate.emote and Enum.AnimationPriority.Action or Enum.AnimationPriority.Idle
                                track.Looped = true; track:Play(0.2)
                            end)
                            if played and current() then self._animationTrack = track; self._animation = animation; return end
                            for _, part in ipairs(connectedParts) do pcall(function() part.Anchored = true end) end
                        end
                        if track then pcall(function() track:Destroy() end) end
                        animation:Destroy()
                    end
                    animator:Destroy()
                end)
            end
            function preview:SetModel(source)
                if self._destroyed then return false end
                -- Accepts a Player, a Model/BasePart, or a name string (a player
                -- nickname or any model on the map) for the preview viewport.
                if type(source) == "string" then
                    local named = nil
                    if Players.FindFirstChild then
                        local ok, found = pcall(function() return Players:FindFirstChild(source) end)
                        if ok then named = found end
                    end
                    if named and named.IsA and named:IsA("Player") then source = named.Character
                    else
                        local ok, found = pcall(function() return workspace:FindFirstChild(source, true) end)
                        source = ok and found or nil
                    end
                end
                if source and source.IsA and source:IsA("Player") then source = source.Character end
                if not source or not source.IsA or not (source:IsA("Model") or source:IsA("BasePart")) then
                    self:_stopAnimation()
                    if self._model then self._model:Destroy(); self._model = nil end
                    placeholder.Visible = true
                    return false
                end
                local wasArchivable = source.Archivable
                local ok, clone = pcall(function() source.Archivable = true; return source:Clone() end)
                pcall(function() source.Archivable = wasArchivable end)
                if not ok or not clone then return false end
                if clone.IsA and not clone:IsA("Model") then
                    local wrap = create("Model", {})
                    local part = clone
                    part.Parent = wrap
                    pcall(function() wrap.PrimaryPart = part end)
                    clone = wrap
                end
                local rootPart, connectedParts = nil, {}
                local success = pcall(function()
                    -- Reset animated Motor6Ds on the clone only. Reconstruct the
                    -- joint graph from the root before anchoring, including accessory
                    -- welds, so a snapshot taken mid-run does not stay in that pose.
                    local joints = {}
                    for _, descendant in ipairs(clone:GetDescendants()) do
                        if descendant:IsA("LuaSourceContainer") or descendant:IsA("Tool") or descendant:IsA("Animator") then
                            descendant:Destroy()
                        elseif descendant:IsA("Motor6D") or descendant:IsA("Weld") then
                            if descendant:IsA("Motor6D") then descendant.Transform = CFrame.new() end
                            if descendant.Part0 and descendant.Part1 then table.insert(joints, descendant) end
                        elseif descendant:IsA("BasePart") then
                            descendant.Anchored = true; descendant.CanCollide = false
                        end
                    end
                    rootPart = clone:FindFirstChild("HumanoidRootPart") or clone.PrimaryPart or clone:FindFirstChild("Torso")
                    if rootPart then
                        local visited = { [rootPart] = true }
                        local queue, index = { rootPart }, 1
                        connectedParts = queue
                        while index <= #queue do
                            local part = queue[index]; index = index + 1
                            for _, joint in ipairs(joints) do
                                local other, pose
                                if joint.Part0 == part and not visited[joint.Part1] then
                                    other = joint.Part1; pose = part.CFrame * joint.C0 * joint.C1:Inverse()
                                elseif joint.Part1 == part and not visited[joint.Part0] then
                                    other = joint.Part0; pose = part.CFrame * joint.C1 * joint.C0:Inverse()
                                end
                                if other then
                                    other.CFrame = pose; visited[other] = true; table.insert(queue, other)
                                end
                            end
                        end
                    end
                    clone.Parent = world
                end)
                if not success then clone:Destroy(); return false end
                self:_stopAnimation()
                if self._model then self._model:Destroy() end
                self._model = clone; self:_fitModel(); placeholder.Visible = false
                self:_animateModel(clone, source, rootPart, connectedParts)
                return true
            end
            function preview:SetVisible(visible) if not self._destroyed then holder.Visible = not not visible end end
            function preview:SetName(value) if not self._destroyed then name.Text = tostring(value or "Player") end end
            function preview:SetStatus(value) if not self._destroyed then status.Text = tostring(value or "") end end
            function preview:SetDetails(value) if not self._destroyed then details.Text = tostring(value or "") end end
            function preview:Destroy()
                if self._destroyed then return end
                self._destroyed = true
                self:_stopAnimation()
                for _, connection in ipairs(self._connections) do connection:Disconnect() end
                if self._model then self._model:Destroy(); self._model = nil end
                holder:Destroy()
            end
            local player = Players.LocalPlayer
            local watchPlayer = nil
            if modelArg and modelArg.IsA and modelArg:IsA("Player") then watchPlayer = modelArg
            elseif type(modelArg) == "string" and Players.FindFirstChild then
                local ok, named = pcall(function() return Players:FindFirstChild(modelArg) end)
                if ok and named and named.IsA and named:IsA("Player") then watchPlayer = named end
            elseif not modelArg then watchPlayer = player end
            preview:SetModel(modelArg or (player and player.Character))
            if watchPlayer then
                local function refresh(character)
                    task.defer(function()
                        if not window._destroyed and not preview._destroyed and watchPlayer.Character == character then
                            preview:SetModel(character)
                        end
                    end)
                end
                if watchPlayer.CharacterAdded then table.insert(preview._connections, bind(window, watchPlayer.CharacterAdded, refresh)) end
                if watchPlayer.CharacterAppearanceLoaded then table.insert(preview._connections, bind(window, watchPlayer.CharacterAppearanceLoaded, refresh)) end
            end
            return preview
        end

        -- "3DModel": a groupbox preview panel showing any model (a player
        -- character or any model on the map). Model = Instance or name string.
        tab["3DModel"] = function(options) return tab:Model3D(options) end
        function tab:CreatePreview(previewOptions) return tab:Model3D(previewOptions) end

        -- "2DPlayer": a groupbox preview panel showing a player's avatar by
        -- nickname (or a Player instance).
        function tab:Player2D(playerOptions)
            playerOptions = playerOptions or {}
            local side = playerOptions.Side
            local column = columns[(side == "Left" or side == "left" or side == 1) and 1 or 3]
            local holder = create("Frame", { Name = "Player2D", Size = UDim2.new(1, -2, 0, playerOptions.Height or 220), BackgroundTransparency = 1 }, column)
            local heading = label(holder, playerOptions.Title or "Player", UDim2.fromOffset(83, 24), accent)
            heading.Position = UDim2.new(0.5, -75, 0, 0); heading.TextSize = fontPixels(13, "medium"); heading.FontFace = mediumFont
            padding(heading, 0, 3, 0, 22)
            heading.BackgroundTransparency = 0.25; heading.BackgroundColor3 = Color3.fromRGB(35, 37, 39); corner(heading, 5)
            local headingIcon = icon(holder, "user", UDim2.fromOffset(13, 13), accent)
            headingIcon.Position = UDim2.new(0.5, -70, 0, 5)
            local panel = create("Frame", { Name = "AvatarPanel", Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 1, -32),
                BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, holder)
            corner(panel, 10)
            local panelOutline = stroke(panel, Color3.fromRGB(225, 225, 225)); panelOutline.Transparency = 0.5
            local avatar = create("ImageLabel", { Name = "Avatar", Position = UDim2.new(0.5, -42, 0, 12), Size = UDim2.fromOffset(84, 84),
                BackgroundColor3 = Color3.fromRGB(30, 31, 42), BorderSizePixel = 0, Image = "" }, panel)
            corner(avatar, 12)
            local avatarText = label(avatar, "?", UDim2.fromScale(1, 1), theme.dim)
            avatarText.TextXAlignment = Enum.TextXAlignment.Center; avatarText.FontFace = semiboldFont; avatarText.TextSize = fontPixels(18, "semibold")
            local playerName = label(panel, "", UDim2.new(1, -16, 0, 16), theme.text)
            playerName.Name = "Player2DName"; playerName.Position = UDim2.new(0, 8, 0, 102); playerName.TextXAlignment = Enum.TextXAlignment.Center; playerName.TextSize = fontPixels(13)
            local playerStatus = label(panel, "", UDim2.new(1, -16, 0, 13), theme.dim)
            playerStatus.Name = "Player2DStatus"; playerStatus.Position = UDim2.new(0, 8, 0, 121); playerStatus.TextXAlignment = Enum.TextXAlignment.Center; playerStatus.TextSize = fontPixels(10)
            local preview = { Frame = holder, Avatar = avatar, _connections = {}, _destroyed = false }
            function preview:SetPlayer(source)
                if self._destroyed then return end
                local userId, shown
                if source and source.IsA and source:IsA("Player") then
                    userId = source.UserId; shown = source.Name
                elseif type(source) == "string" then
                    shown = source
                    local named = nil
                    if Players.FindFirstChild then
                        local ok, found = pcall(function() return Players:FindFirstChild(source) end)
                        if ok then named = found end
                    end
                    if named and named.IsA and named:IsA("Player") then userId = named.UserId end
                    if not userId and Players.GetUserIdFromNameAsync then
                        local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(source) end)
                        if ok and tonumber(id) then userId = tonumber(id) end
                    end
                elseif source == nil then
                    local localPlayer = Players.LocalPlayer
                    if localPlayer then userId = localPlayer.UserId; shown = localPlayer.Name end
                end
                playerName.Text = shown or "Player"
                avatarText.Text = string.upper(string.sub(shown or "?", 1, 2))
                local idNumber = tonumber(userId)
                if idNumber and idNumber > 0 then
                    avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(math.floor(idNumber)) .. "&w=150&h=150"
                else
                    avatar.Image = ""
                end
                avatarText.Visible = avatar.Image == ""
            end
            function preview:SetName(value) if not self._destroyed then playerName.Text = tostring(value or "") end end
            function preview:SetStatus(value) if not self._destroyed then playerStatus.Text = tostring(value or "") end end
            function preview:SetVisible(visible) if not self._destroyed then holder.Visible = not not visible end end
            function preview:Destroy()
                if self._destroyed then return end
                self._destroyed = true
                for _, connection in ipairs(self._connections) do connection:Disconnect() end
                holder:Destroy()
            end
            preview:SetPlayer(playerOptions.Player)
            return preview
        end
        tab["2DPlayer"] = function(options) return tab:Player2D(options) end

        function tab:CreateSection(sectionOptions)
            sectionOptions = sectionOptions or {}
            local side = sectionOptions.Side
            local column = columns[(side == "Right" or side == "right" or side == 2) and 2 or 1]
            local section = { _window = window, _entries = {}, _entryByObject = {} }
            local wrapper = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, column)
            section._wrapper = wrapper
            list(wrapper, 0)
            local sectionTitle = label(wrapper, string.upper(sectionOptions.Name or "Section"), UDim2.new(1, 0, 0, reference.headingHeight + 5), theme.dim)
            sectionTitle.TextSize = fontPixels(10); sectionTitle.TextColor3 = Color3.fromRGB(92, 94, 102); padding(sectionTitle, 0, 0, 5, reference.padding)
            local panel = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = Color3.fromRGB(21, 21, 29), BackgroundTransparency = 0.147, BorderSizePixel = 0 }, wrapper)
            corner(panel, 15); local panelStroke = stroke(panel, Color3.fromRGB(60, 60, 60)); panelStroke.Transparency = 0.765
            padding(panel, 7, reference.padding, 7, reference.padding); list(panel, reference.rowGap)
            local function register(object, name, flag, description)
                local entry = { object = object, name = tostring(name or ""), userVisible = true,
                    separator = object:FindFirstChild("RowSeparator") }
                section._entryByObject[object] = entry
                if type(description) == "string" and description ~= "" then
                    object.Active = true
                    bind(window, object.MouseEnter, function() if entry.enabled ~= false then window:_beginTooltip(object, tostring(name or ""), description) end end)
                    bind(window, object.MouseLeave, function() window:_hideTooltip(false) end)
                end
                if flag then
                    object.Active = true
                    bind(window, object.InputBegan, function(input)
                        if entry.enabled ~= false and input.UserInputType == Enum.UserInputType.MouseButton2 then window:OpenBindingEditor(flag, object) end
                    end)
                end
                table.insert(section._entries, entry)
                if search.Text ~= "" then applySearch() else section._wrapper.Visible = true; updateSeparators(section) end
                return object
            end
            local function row(parent, height)
                local object = create("Frame", { Size = UDim2.new(1, 0, 0, height or reference.rowHeight), BackgroundTransparency = 1 }, parent or panel)
                create("Frame", { Name = "RowSeparator", Position = UDim2.fromOffset(0, -8), Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = Color3.fromRGB(36, 38, 46), BackgroundTransparency = 0.53,
                    BorderSizePixel = 0, Visible = false }, object)
                return object
            end
            -- Color is kept as Color3 for backwards compatibility. Alpha is
            -- a separate opacity value: 0 is transparent, 1 is opaque.
            local function installAlpha(item, swatch, opts)
                local alpha = math.clamp(tonumber(opts.Alpha) or 1, 0, 1)
                function item:GetAlpha() return alpha end
                function item:SetAlpha(value, silent)
                    local n = tonumber(value)
                    if not n then return end
                    alpha = math.clamp(n, 0, 1); swatch.BackgroundTransparency = 1 - alpha
                    publishValue(opts.AlphaFlag, alpha, opts.AlphaCallback, silent)
                    if window._popup and window._popup.anchor == swatch and window._popup.refresh then window._popup.refresh() end
                end
                item:SetAlpha(alpha, true)
                registerConfigField(opts.AlphaFlag, function() return item:GetAlpha() end,
                    function(v, silent) item:SetAlpha(v, silent) end,
                    function(v) return type(v) == "number" and v >= 0 and v <= 1 end,
                    function(silent) publishValue(opts.AlphaFlag, alpha, opts.AlphaCallback, silent) end)
            end
            local function attachColor(container, opts, rightOffset, item)
                if typeof(opts.Color) ~= "Color3" then return end
                local selectedColor = opts.Color
                local swatch = button(container, "", UDim2.fromOffset(16, 16), selectedColor)
                swatch.Name = "ColorSwatch"
                swatch.Position = UDim2.new(1, -rightOffset, 0.5, -8)
                swatch:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 5)
                function item:GetColor() return selectedColor end
                function item:SetColor(value, silent)
                    if typeof(value) ~= "Color3" then return end
                    selectedColor = value; swatch.BackgroundColor3 = value
                    publishValue(opts.ColorFlag, value, opts.ColorCallback, silent)
                    if window._popup and window._popup.anchor == swatch and window._popup.refresh then window._popup.refresh() end
                end
                item:SetColor(selectedColor, true)
                registerConfigField(opts.ColorFlag, function() return item:GetColor() end,
                    function(v, silent) item:SetColor(v, silent) end, function(v) return typeof(v) == "Color3" end,
                    function(silent) publishValue(opts.ColorFlag, selectedColor, opts.ColorCallback, silent) end)
                installAlpha(item, swatch, opts)
                bind(window, swatch.MouseButton2Click, function()
                    if item._enabled == false then return end
                    openColorClipboard(swatch, item)
                end)
                bind(window, swatch.MouseButton1Click, function()
                    if item._enabled == false then return end
                    openColorPicker(swatch, function() return item:GetColor() end, function(v) item:SetColor(v) end,
                        function() return item:GetAlpha() end, function(v) item:SetAlpha(v) end, opts.Colors, opts.Settings)
                end)
            end
            local function attachSettings(container, opts, rightOffset, item)
                if type(opts.Settings) ~= "table" or #opts.Settings == 0 then return end
                if typeof(opts.Color) == "Color3" or typeof(opts.Default) == "Color3" then return end
                local moreButton = button(container, "", UDim2.fromOffset(22, 22), theme.control)
                moreButton.Name = "SettingsButton"; moreButton.BackgroundTransparency = 1
                moreButton.Position = UDim2.new(1, -rightOffset, 0.5, -11)
                local glyph = icon(moreButton, "more", UDim2.fromOffset(13, 13), theme.text)
                glyph.Position = UDim2.fromOffset(math.floor((22 - 13) / 2 + 0.5), math.floor((22 - 13) / 2 + 0.5))
                bind(window, moreButton.MouseButton1Click, function()
                    if item._enabled == false then return end
                    openSettingsPopup(moreButton, opts.Name or "", opts.Settings)
                end)
            end
            local function control(flag, initial, render, fn)
                local value = initial
                local result = {}
                function result:Get() return value end
                function result:Set(nextValue, silent)
                    value = nextValue; render(value)
                    publishValue(flag, value, fn, silent)
                end
                result:Set(initial, true)
                local initialKind = typeof(initial)
                registerConfigField(flag, function() return result:Get() end,
                    function(v, silent) result:Set(v, silent) end,
                    function(v)
                        if result._configValidate then return result._configValidate(v) end
                        return typeof(v) == initialKind
                    end,
                    function(silent) publishValue(flag, value, fn, silent) end)
                return result
            end
            local function installState(item, container, opts)
                local entry = section._entryByObject[container]
                item._enabled = true
                local mask = button(container, "", UDim2.fromScale(1, 1), theme.background)
                mask.Name = "DisabledMask"; mask.Visible = false; mask.BackgroundTransparency = 0.26; mask.ZIndex = 20
                function item:SetEnabled(enabled)
                    enabled = not not enabled
                    if self._enabled == enabled then return end
                    self._enabled, entry.enabled = enabled, enabled
                    mask.Visible = not enabled
                    if not enabled then
                        closePopup()
                        if window._hideTooltip then window:_hideTooltip(true) end
                        if self._onDisable then self._onDisable() end
                    end
                end
                function item:IsEnabled() return self._enabled end
                function item:SetVisible(visible)
                    visible = not not visible
                    if entry.userVisible == visible then return end
                    entry.userVisible = visible
                    if not visible and self._onHide then self._onHide() end
                    applySearch()
                end
                function item:IsVisible() return entry.userVisible end
                if type(opts.Settings) == "table" and #opts.Settings > 0 and typeof(opts.Color) ~= "Color3" and typeof(opts.Default) ~= "Color3" then
                    local right = 58
                    if container:FindFirstChild("DropdownButton") then right = reference.selectWidth + 26
                    elseif container:FindFirstChild("SliderValue") then right = 50
                    elseif container:FindFirstChild("KeybindButton") or container:FindFirstChild("KeybindModeButton") then right = 86
                    elseif container:FindFirstChildOfClass("TextBox") then right = 151 end
                    attachSettings(container, opts, right, item)
                end
                if opts.Disabled then item:SetEnabled(false) end
                if opts.Visible == false then item:SetVisible(false) end
                return item
            end
            function section:Label(text)
                local container = register(row(nil, 36), text)
                return label(container, text, UDim2.fromScale(1, 1), theme.text)
            end
            function section:Button(opts)
                opts = opts or {}
                local container = register(row(nil, 38), opts.Name or "Button", nil, opts.Description)
                local action = button(container, opts.Name or "Button", UDim2.new(1, 0, 0, 29), theme.control)
                action.Position = UDim2.fromOffset(0, 4)
                bind(window, action.MouseButton1Click, function() callback(opts.Callback) end)
                return action
            end
            function section:Popper(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Popper", nil, opts.Description)
                local hit = button(container, "", UDim2.fromScale(1, 1), theme.control)
                hit.Name = "PopperRow"; hit.BackgroundTransparency = 1
                local nameLabel = label(container, opts.Name or "", UDim2.new(1, -44, 1, 0), theme.text)
                nameLabel.Position = UDim2.fromOffset(12, 0); nameLabel.TextXAlignment = Enum.TextXAlignment.Left
                local arrow = icon(container, "chevron-right", UDim2.fromOffset(13, 13), theme.text)
                arrow.Name = "PopperArrow"; arrow.Position = UDim2.new(1, -25, 0.5, -6)
                local item = {}
                bind(window, hit.MouseButton1Click, function()
                    if item._enabled == false then return end
                    openSettingsPopup(hit, opts.Name or "", opts.Settings or {})
                end)
                return installState(item, container, { Disabled = opts.Disabled, Visible = opts.Visible })
            end
            function section:Toggle(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Toggle", opts.Flag, opts.Description)
                local labelWidth = typeof(opts.Color) == "Color3" and -60 or -38
                local rowHit = button(container, "", UDim2.new(1, labelWidth, 1, 0), theme.panel)
                rowHit.Name = "ToggleRowHit"; rowHit.BackgroundTransparency = 1
                local toggleLabel = label(container, opts.Name or "Toggle", UDim2.new(1, labelWidth, 1, 0))
                local track = button(container, "", UDim2.fromOffset(32, 20), Color3.fromRGB(4, 10, 16))
                track.Position = UDim2.new(1, -32, 0.5, -10); track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 10)
                local knob = create("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = theme.muted, BorderSizePixel = 0 }, track)
                corner(knob, 8)
                local firstRender = true
                local item = control(opts.Flag, not not opts.Default, function(value)
                    local trackColor = value and accent or Color3.fromRGB(4, 10, 16)
                    toggleLabel.TextColor3 = value and Color3.fromRGB(242, 242, 242) or theme.text
                    local knobPosition = UDim2.fromOffset(value and 14 or 2, 2)
                    local knobColor = value and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(128, 141, 152)
                    if firstRender then
                        firstRender = false
                        track.BackgroundColor3 = trackColor; knob.Position = knobPosition; knob.BackgroundColor3 = knobColor
                    else
                        local info = TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
                        TweenService:Create(track, info, { BackgroundColor3 = trackColor }):Play()
                        TweenService:Create(knob, info, { Position = knobPosition, BackgroundColor3 = knobColor }):Play()
                    end
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent) originalSet(self, not not value, silent) end
                attachColor(container, opts, 54, item)
                bind(window, track.MouseButton1Click, function() if item._enabled ~= false then item:Set(not item:Get()) end end)
                bind(window, rowHit.MouseButton1Click, function() if item._enabled ~= false then item:Set(not item:Get()) end end)
                return installState(item, container, opts)
            end
            function section:Slider(opts)
                opts = opts or {}
                local min, max = tonumber(opts.Min) or 0, tonumber(opts.Max) or 100
                assert(max > min, "Slider Max must be greater than Min")
                local step = tonumber(opts.Step) or 1; assert(step > 0, "Slider Step must be positive")
                local container = register(row(), opts.Name or "Slider", opts.Flag, opts.Description)
                local total = math.min(reference.innerWidth * 0.68, math.floor(reference.innerWidth / 2.2 + 1e-6) + 12)
                label(container, opts.Name or "Slider", UDim2.new(1, -(total + 6), 1, 0))
                local valueText = create("TextBox", { Name = "SliderValue", Size = UDim2.fromOffset(24, reference.rowHeight),
                    BackgroundColor3 = theme.control, BorderSizePixel = 0, Text = "", TextColor3 = theme.muted, TextSize = fontPixels(13),
                    TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, container)
                corner(valueText, 6)
                padding(valueText, 0, 6, 0, 6)
                local hit = button(container, "", UDim2.fromOffset(1, reference.rowHeight), theme.panel)
                hit.Name = "SliderHit"; hit.BackgroundTransparency = 1
                local bar = create("Frame", { Name = "SliderBar", Position = UDim2.new(0, 0, 0.5, -2),
                    Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(28, 33, 44), BorderSizePixel = 0 }, hit)
                corner(bar, 2)
                local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent, BorderSizePixel = 0 }, bar); corner(fill, 2)
                local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, bar); corner(knob, 6)
                local sliderWidth, initializing = 1, true
                local motion = create("NumberValue", { Name = "SliderMotion", Value = 0 }, hit)
                local activeTween, targetRatio
                local function layoutSlider()
                    local bounds = valueText.TextBounds
                    local textWidth = bounds and bounds.X > 0 and bounds.X / math.max(scale.Scale, 0.01) or #valueText.Text * 7
                    local numberWidth = math.min(math.max(24, textWidth + 12), reference.innerWidth * 0.42)
                    sliderWidth = math.max(1, total - numberWidth - 12)
                    valueText.Size = UDim2.fromOffset(numberWidth, reference.rowHeight)
                    valueText.Position = UDim2.new(1, -numberWidth, 0.5, -reference.rowHeight / 2)
                    hit.Size = UDim2.fromOffset(sliderWidth, reference.rowHeight)
                    hit.Position = UDim2.new(1, -total, 0.5, -reference.rowHeight / 2)
                    local inset = math.min(6, math.max(0, (sliderWidth - 4) / 2))
                    local center = inset + (sliderWidth - 2 * inset) * motion.Value
                    knob.Position = UDim2.new(0, center, 0.5, 0)
                    fill.Size = UDim2.new(0, math.max(0, center - 6), 1, 0)
                end
                bind(window, valueText:GetPropertyChangedSignal("TextBounds"), layoutSlider)
                bind(window, motion:GetPropertyChangedSignal("Value"), layoutSlider)
                local item = control(opts.Flag, min, function(value)
                    local nextRatio = (value - min) / (max - min)
                    valueText.Text = tostring(value) .. (opts.Suffix or "")
                    if initializing then
                        motion.Value = nextRatio
                    elseif targetRatio ~= nextRatio then
                        if activeTween then activeTween:Cancel() end
                        activeTween = TweenService:Create(motion, TweenInfo.new(0.12, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Value = nextRatio })
                        activeTween:Play()
                    end
                    targetRatio = nextRatio
                    layoutSlider()
                end, opts.Callback)
                item._configValidate = function(v)
                    return type(v) == "number" and v == v and v >= min and v <= max
                end
                local originalSet = item.Set
                function item:Set(value, silent)
                    value = tonumber(value) or min
                    value = math.clamp(min + math.floor((value - min) / step + 0.5) * step, min, max)
                    originalSet(self, math.floor(value * 1000000 + 0.5) / 1000000, silent)
                end
                item:Set(opts.Default or min, true)
                initializing = false
                item._sliderMotion = motion
                item._onDisable = function() pcall(function() valueText:ReleaseFocus() end) end
                bind(window, valueText.FocusLost, function()
                    if item._enabled == false then valueText.Text = tostring(item:Get()) .. (opts.Suffix or ""); layoutSlider(); return end
                    local raw = valueText.Text
                    local parsed = tonumber(raw) or tonumber(raw:match("^%s*([+-]?%d*%.?%d+)"))
                    if parsed then item:Set(parsed)
                    else valueText.Text = tostring(item:Get()) .. (opts.Suffix or ""); layoutSlider() end
                end)
                local sliding = false
                local function update(input)
                    if item._enabled == false or bar.AbsoluteSize.X <= 0 then return end
                    item:Set(min + math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1) * (max - min))
                end
                bind(window, hit.InputBegan, function(input)
                    if item._enabled == false then return end
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = input; update(input) end
                end)
                bind(window, UserInputService.InputChanged, function(input) if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input == sliding) then update(input) end end)
                bind(window, UserInputService.InputEnded, function(input)
                    if input == sliding or (sliding and sliding.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then sliding = false end
                end)
                bind(window, UserInputService.WindowFocusReleased, function() sliding = false end)
                return installState(item, container, opts)
            end
            function section:Dropdown(opts)
                opts = opts or {}
                local items, multi = opts.Items or {}, opts.Multi == true
                local container = register(row(), opts.Name or "Dropdown", opts.Flag, opts.Description)
                local labelWidth = -(reference.selectWidth + (typeof(opts.Color) == "Color3" and 28 or 6))
                local rowHit = button(container, "", UDim2.new(1, labelWidth, 1, 0), theme.panel)
                rowHit.Name = "DropdownRowHit"; rowHit.BackgroundTransparency = 1
                label(container, opts.Name or "Dropdown", UDim2.new(1, labelWidth, 1, 0))
                local selectButton = button(container, "", UDim2.fromOffset(reference.selectWidth, reference.rowHeight), theme.control)
                selectButton.Name = "DropdownButton"; selectButton.BackgroundTransparency = (1 - 0.470588267) * 0.5
                local selectStroke = stroke(selectButton, Color3.fromRGB(60, 60, 60)); selectStroke.Transparency = 0.80; selectStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                selectButton.Position = UDim2.new(1, -reference.selectWidth, 0.5, -reference.rowHeight / 2)
                local selectedLabel = label(selectButton, "", UDim2.new(1, -26, 1, 0), theme.muted)
                selectedLabel.Position = UDim2.fromOffset(6, 0); selectedLabel.TextSize = fontPixels(13); selectedLabel.TextColor3 = Color3.fromRGB(189, 189, 194)
                local arrow = icon(selectButton, "chevron-down", UDim2.fromOffset(11, 11), Color3.fromRGB(189, 189, 194))
                arrow.Name = "DropdownArrow"; arrow.Position = UDim2.new(1, -17, 0.5, -6)
                local function copy(t)
                    local result = {}; for _, v in ipairs(t) do table.insert(result, v) end; return result
                end
                local function display(value)
                    if not multi then return value ~= nil and tostring(value) or "Select" end
                    local labels = {}; for _, v in ipairs(value or {}) do table.insert(labels, tostring(v)) end
                    if #labels == 0 then return "Select" end
                    local text = table.concat(labels, ", ")
                    if #text >= 15 then
                        local initials = {}; for _, v in ipairs(labels) do table.insert(initials, string.sub(v, 1, 1)) end
                        return table.concat(initials, ", ")
                    end
                    return text
                end
                local item = control(opts.Flag, multi and {} or nil, function(value) selectedLabel.Text = display(value) end, opts.Callback)
                local originalSet, originalGet = item.Set, item.Get
                if opts.Flag then
                    local field = window._configFields[opts.Flag]
                    field.choices = function() return items end
                    field.multiple = multi
                end
                item._configValidate = function(value)
                    if not multi then return value == nil or table.find(items, value) ~= nil end
                    if type(value) ~= "table" then return false end
                    local seen = {}
                    for _, v in ipairs(value) do
                        if not table.find(items, v) or seen[v] then return false end
                        seen[v] = true
                    end
                    return true
                end
                function item:Get()
                    local value = originalGet(self)
                    return multi and copy(value or {}) or value
                end
                function item:Set(value, silent)
                    if multi then
                        if type(value) ~= "table" then return end
                        local filtered = {}
                        for _, allowed in ipairs(items) do
                            if table.find(value, allowed) and not table.find(filtered, allowed) then table.insert(filtered, allowed) end
                        end
                        originalSet(self, filtered, silent)
                    else
                        if value ~= nil and not table.find(items, value) then return end
                        originalSet(self, value, silent)
                    end
                    if window._popup and window._popup.anchor == selectButton and window._popup.refresh then window._popup.refresh() end
                end
                function item:Refresh(newItems, default)
                    assert(type(newItems) == "table", "Dropdown items must be a table")
                    local previous = self:Get()
                    items = newItems
                    if window._popup and window._popup.anchor == selectButton then closePopup() end
                    if multi then self:Set(default ~= nil and default or previous)
                    elseif default ~= nil and table.find(items, default) then self:Set(default)
                    elseif not table.find(items, previous) then self:Set(nil) end
                    if opts.Flag then
                        for _, binding in ipairs(window:GetBindings(opts.Flag)) do
                            if not item._configValidate(binding:GetValue()) then binding:Destroy(true) end
                        end
                    end
                end
                item:Set(opts.Default ~= nil and opts.Default or (multi and {} or items[1]), true)
                attachColor(container, opts, reference.selectWidth + 22, item)
                local function open()
                    if item._enabled == false then return end
                    if window._popup and window._popup.anchor == selectButton then closePopup(); return end
                    closePopup()
                    if #items == 0 then return end
                    local uiScale = scale.Scale
                    local playersStyle = opts.PopupStyle == "Players" or (opts.PopupStyle == nil and tab.Name == "Players" and tab._parent and tab._parent.Name == "Visuals")
                    local markWidth = 23
                    local width = playersStyle and selectButton.AbsoluteSize.X or 140 * uiScale
                    for _, value in ipairs(items) do
                        local extra = 38 + (multi and markWidth or 0)
                        width = math.max(width, (referenceTextWidth(value) + extra) * uiScale)
                    end
                    width = math.min(width, math.max(1, popupLayer.AbsoluteSize.X - 12 * uiScale))
                    local rowHeight = (reference.fontHeight + 4) * uiScale
                    local fullHeight = #items * rowHeight + 14 * uiScale
                    local maxHeight = math.min(8 * rowHeight + 14 * uiScale, popupLayer.AbsoluteSize.Y - 12 * uiScale)
                    local height = math.min(fullHeight, math.max(rowHeight + 14 * uiScale, maxHeight))
                    local frame = create("CanvasGroup", { Name = "DropdownPopup", Size = UDim2.fromOffset(width, height),
                        BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0,
                        BorderSizePixel = 0, ClipsDescendants = true }, popupLayer)
                    corner(frame, 10 * uiScale); local edge = stroke(frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
                    local scroll = create("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
                        BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = theme.muted,
                        CanvasSize = UDim2.fromOffset(0, fullHeight) }, frame)
                    padding(scroll, 7 * uiScale, 7 * uiScale, 7 * uiScale, 7 * uiScale); list(scroll, 0)
                    local popup = { frame = frame, anchor = selectButton, width = width, height = height,
                        placement = "below", gap = 5 * uiScale,
                        referenceFit = true, connections = {} }
                    window._popup = popup
                    local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
                    track(selectButton:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
                    track(selectButton:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
                    if popup.positionAnchor then track(container:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end) end
                    local choices = {}
                    for _, value in ipairs(items) do
                        local option = button(scroll, "", UDim2.new(1, 0, 0, rowHeight), theme.control)
                        option.Name = "DropdownOption"; option.BackgroundTransparency = 1
                        corner(option, 6 * uiScale)
                        local mark
                        if multi then
                            mark = icon(option, "check", UDim2.fromOffset(13 * uiScale, 13 * uiScale), theme.text)
                            mark.Position = UDim2.new(0, 12 * uiScale, 0.5, -7 * uiScale)
                        end
                        -- Single rows have no checkmark column (players_ui
                        -- reference); multi rows keep the 34px check column.
                        local captionX = multi and 34 or 12
                        local caption = label(option, tostring(value), UDim2.new(1, -(captionX + 12) * uiScale, 1, 0), theme.muted)
                        caption.Position = UDim2.fromOffset(captionX * uiScale, 0); caption.TextSize = fontPixels(13) * uiScale
                        table.insert(choices, { value = value, mark = mark, caption = caption })
                        track(option.MouseEnter, function() TweenService:Create(option, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.41 }):Play() end)
                        track(option.MouseLeave, function() TweenService:Create(option, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play() end)
                        track(option.MouseButton1Click, function()
                            if multi then
                                local values, nextValues = item:Get(), {}
                                local selected = table.find(values, value) ~= nil
                                for _, v in ipairs(values) do if v ~= value then table.insert(nextValues, v) end end
                                if not selected then table.insert(nextValues, value) end
                                item:Set(nextValues)
                            else item:Set(value); closePopup() end
                        end)
                    end
                    function popup.refresh()
                        local value = item:Get()
                        for _, choice in ipairs(choices) do
                            local selected = multi and table.find(value, choice.value) ~= nil or (not multi and value == choice.value)
                            if choice.mark then choice.mark.Visible = selected end
                            choice.caption.TextColor3 = selected and theme.text or theme.muted
                        end
                    end
                    popup.refresh(); updatePopupPosition(popup)
                    animatePopup(frame)
                end
                bind(window, selectButton.MouseButton1Click, open)
                bind(window, rowHit.MouseButton1Click, open)
                return installState(item, container, opts)
            end
            function section:MultiDropdown(options)
                local copy = {}; for key, value in pairs(options or {}) do copy[key] = value end
                copy.Multi = true
                return self:Dropdown(copy)
            end
            function section:Textbox(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Textbox", opts.Flag, opts.Description)
                label(container, opts.Name or "Textbox", UDim2.new(1, -132, 1, 0))
                local box = create("TextBox", { Position = UDim2.new(1, -125, 0.5, -12), Size = UDim2.fromOffset(125, 24),
                    BackgroundColor3 = theme.control, BorderSizePixel = 0, TextColor3 = theme.text, PlaceholderColor3 = theme.muted,
                    PlaceholderText = opts.Placeholder or "Enter text...", Text = "", TextSize = 14,
                    ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, container)
                corner(box, 4); padding(box, 0, 7, 0, 7)
                local item = control(opts.Flag, tostring(opts.Default or ""), function(value) box.Text = tostring(value) end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent) originalSet(self, tostring(value or ""), silent) end
                item._onDisable = function() pcall(function() box:ReleaseFocus() end) end
                bind(window, box.FocusLost, function()
                    if item._enabled ~= false then item:Set(box.Text) else box.Text = item:Get() end
                end)
                return installState(item, container, opts)
            end
            function section:Colorpicker(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Color", opts.Flag, opts.Description)
                label(container, opts.Name or "Color", UDim2.new(1, -38, 1, 0))
                local swatch = button(container, "", UDim2.fromOffset(16, 16), theme.control)
                swatch.Name = "ColorSwatch"; swatch.Position = UDim2.new(1, -16, 0.5, -8)
                local item = control(opts.Flag, opts.Default or Color3.fromRGB(255, 255, 255), function(value)
                    swatch.BackgroundColor3 = value
                    if window._popup and window._popup.anchor == swatch and window._popup.refresh then window._popup.refresh() end
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if typeof(value) ~= "Color3" then return end
                    originalSet(self, value, silent)
                end
                installAlpha(item, swatch, opts)
                bind(window, swatch.MouseButton1Click, function()
                    if item._enabled == false then return end
                    openColorPicker(swatch, function() return item:Get() end, function(v) item:Set(v) end,
                        function() return item:GetAlpha() end, function(v) item:SetAlpha(v) end, opts.Colors, opts.Settings)
                end)
                return installState(item, container, opts)
            end
            function section:Keybind(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Keybind", opts.Flag, opts.Description)
                local showMode = opts.Mode ~= nil or opts.ModeSelector == true
                label(container, opts.Name or "Keybind", UDim2.new(1, showMode and -155 or -85, 1, 0))
                local keyButton = button(container, "", UDim2.fromOffset(70, 24), theme.control)
                keyButton.Name = "KeybindButton"; keyButton.Position = UDim2.new(1, -70, 0.5, -12)
                local modeButton
                if showMode then
                    modeButton = button(container, "", UDim2.fromOffset(65, 24), theme.control)
                    modeButton.Name = "KeybindMode"; modeButton.Position = UDim2.new(1, -140, 0.5, -12)
                end
                local item = control(opts.Flag, opts.Default or Enum.KeyCode.Unknown, function(value) keyButton.Text = inputName(value) end, opts.Changed)
                item._configValidate = function(value) return typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode end
                local function normalizeMode(value)
                    if type(value) ~= "string" then return nil end
                    local key = string.lower(value)
                    if key == "press" then return "Press" elseif key == "toggle" then return "Toggle" elseif key == "hold" then return "Hold" end
                end
                local mode, active, down = normalizeMode(opts.Mode) or "Press", false, false
                local capturing = false
                function item:IsActive() return active end
                function item:GetMode() return mode end
                local function setActive(value, silent, key)
                    value = not not value
                    if active == value then return end
                    active = value; setFlag(window, opts.ActiveFlag, active)
                    if not silent then
                        callback(opts.Callback, key or item:Get(), active)
                        callback(opts.ActiveChanged, active)
                    end
                end
                setFlag(window, opts.ActiveFlag, false)
                setFlag(window, opts.ModeFlag, mode)
                if modeButton then modeButton.Text = mode end
                registerConfigField(opts.ModeFlag, function() return mode end,
                    function(v, silent) item:SetMode(v, silent) end,
                    function(v) return normalizeMode(v) ~= nil end)
                function item:SetMode(value, silent)
                    local nextMode = normalizeMode(value)
                    if not nextMode or nextMode == mode then return end
                    setActive(false, silent, item:Get()); down = false; mode = nextMode
                    setFlag(window, opts.ModeFlag, mode)
                    if modeButton then modeButton.Text = mode end
                    if not silent then callback(opts.ModeChanged, mode) end
                end
                local originalSet = item.Set
                function item:Set(value, silent)
                    if typeof(value) ~= "EnumItem" or value.EnumType ~= Enum.KeyCode then return end
                    if value ~= self:Get() then setActive(false, silent, self:Get()); down = false end
                    originalSet(self, value, silent)
                end
                local function cancelCapture()
                    if not capturing then return end
                    capturing = false; window._capturingKey = false; keyButton.Text = inputName(item:Get())
                end
                item._onDisable = function() cancelCapture(); setActive(false, false, item:Get()); down = false end
                item._onHide = cancelCapture
                bind(window, keyButton.MouseButton1Click, function()
                    if item._enabled == false or window._capturingKey then return end
                    closePopup(); resetBindings(false); capturing = true; window._capturingKey = true; keyButton.Text = "..."
                end)
                bind(window, gui:GetPropertyChangedSignal("Enabled"), function() if not gui.Enabled then cancelCapture() end end)
                if modeButton then
                    bind(window, modeButton.MouseButton1Click, function()
                        if item._enabled == false then return end
                        if window._popup and window._popup.anchor == modeButton then closePopup(); return end
                        closePopup()
                        local unit = scale.Scale
                        local popup = { anchor = modeButton, width = 140 * unit, height = 110 * unit,
                            placement = "below", gap = 5 * unit, connections = {} }
                        popup.frame = create("CanvasGroup", { Name = "KeybindModePopup", Size = UDim2.fromOffset(popup.width, popup.height),
                            BackgroundColor3 = Color3.fromRGB(18, 18, 26), BackgroundTransparency = 0, BorderSizePixel = 0 }, popupLayer)
                        corner(popup.frame, 8 * unit); local edge = stroke(popup.frame, Color3.fromRGB(60, 60, 60)); edge.Transparency = 0.765
                        window._popup = popup
                        local function track(signal, fn) table.insert(popup.connections, signal:Connect(fn)) end
                        track(modeButton:GetPropertyChangedSignal("AbsolutePosition"), function() updatePopupPosition(popup) end)
                        track(modeButton:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
                        for index, choice in ipairs({ "Toggle", "Hold", "Press" }) do
                            local option = button(popup.frame, choice, UDim2.fromOffset(126 * unit, 32 * unit), theme.control)
                            option.Name = "KeybindModeOption"; option.Position = UDim2.fromOffset(7 * unit, (7 + (index - 1) * 32) * unit)
                            option.TextSize = 15 * unit; option.BackgroundTransparency = 1
                            option.TextColor3 = mode == choice and theme.text or theme.muted
                            track(option.MouseEnter, function() TweenService:Create(option, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 0.41 }):Play() end)
                            track(option.MouseLeave, function() TweenService:Create(option, TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play() end)
                            track(option.MouseButton1Click, function() item:SetMode(choice); closePopup() end)
                        end
                        updatePopupPosition(popup)
                        animatePopup(popup.frame)
                    end)
                end
                bind(window, UserInputService.InputBegan, function(input, processed)
                    if item._enabled == false then return end
                    if capturing then
                        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                        capturing = false; window._capturingKey = false; window._lastCapturedInput = input
                        task.defer(function() if window._lastCapturedInput == input then window._lastCapturedInput = nil end end)
                        if input.KeyCode == Enum.KeyCode.Escape then item:Set(Enum.KeyCode.Unknown) else item:Set(input.KeyCode) end
                    elseif not processed and not window._capturingKey and window._lastCapturedInput ~= input and input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == item:Get() then
                        local focused = false
                        if type(UserInputService.GetFocusedTextBox) == "function" then focused = UserInputService:GetFocusedTextBox() ~= nil end
                        if focused then return end
                        if mode == "Press" then callback(opts.Callback, input.KeyCode)
                        elseif not down then
                            down = true
                            if mode == "Hold" then setActive(true, false, input.KeyCode)
                            else setActive(not active, false, input.KeyCode) end
                        end
                    end
                end)
                bind(window, UserInputService.InputEnded, function(input)
                    if input.KeyCode == item:Get() then
                        down = false
                        if mode == "Hold" then setActive(false, false, input.KeyCode) end
                    end
                end)
                bind(window, UserInputService.WindowFocusReleased, function()
                    cancelCapture(); down = false
                    if mode == "Hold" then setActive(false, false, item:Get()) end
                end)
                return installState(item, container, opts)
            end
            table.insert(self._sections, section); table.insert(window._sections, section)
            if search.Text ~= "" then applySearch() end
            return section
        end
        return tab
    end
    return window
end

return Library
