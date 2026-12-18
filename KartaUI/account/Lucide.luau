--[[
# MIT License

Copyright (c) 2023 Latte Softworks <https://latte.to>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

# Lucide License (ISC)

Lucide Icons (this package's icon sources) are licensed under ISC License. You can view it online directly at <https://lucide.dev/license>.

## ISC License

Copyright (c) for portions of Lucide are held by Cole Bemis 2013-2022 as part of Feather (MIT). All other copyright (c) for Lucide are held by Lucide Contributors 2022.

Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

]]
-- latte-soft/lucide-roblox, 48px atlas
local sprites = {
    ["eye"] = {16898613353, 771, 563},
    ["eye-off"] = {16898613353, 820, 514},
    ["copy"] = {16898613044, 918, 612},
    ["external-link"] = {16898613353, 257, 820},
    ["link"] = {16898613509, 918, 453},
    ["wifi-off"] = {16898613869, 918, 759},
    ["loader-circle"] = {16898613509, 820, 857},
    ["arrow-left"] = {16898612629, 98, 918},
    ["house"] = {16898613509, 820, 147},
    ["map"] = {16898613613, 306, 771},
    ["layout-grid"] = {16898613509, 918, 404},
    ["search"] = {16898613699, 918, 857},
    ["minus"] = {16898613613, 771, 196},
    ["x"] = {16898613869, 869, 906},
    ["circle-check"] = {16898612819, 869, 710},
    ["log-out"] = {16898613509, 820, 955},
}

local function lucide(view, parent, name, x, y, size, color)
    local rect = sprites[name]
    local image = view:box(parent, x, y, size, size, nil, nil, nil, "ImageLabel")
    image.Name = name
    image.Image = "rbxassetid://" .. rect[1]
    image.ImageRectOffset = Vector2.new(rect[2], rect[3])
    image.ImageRectSize = Vector2.new(48, 48)
    image.ScaleType = Enum.ScaleType.Fit
    view:color(image, "ImageColor3", color or "Accent")
    return image
end
