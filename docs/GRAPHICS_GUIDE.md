# Graphics guide / 畫質指南

English first, 繁體中文在後半部。 Every number was measured with this version of the game; how to repeat it stands at the end.

## In one minute

- Start the game, choose **Measure now** when it asks, then **Use this preset**. On the Mac this game was made for (MacBook Pro 14", Apple M5 with 10 GPU cores, 24 GB, macOS 26.2) the answer is **Medium**.
- Leave the frame limit at **60** and vertical sync **on**. A picture that arrives evenly feels better than a higher number that wavers, and the machine stays quieter.
- Keep the power adapter connected. The Low Power Mode of macOS slows the graphics chip.

## What a preset is

A preset fixes the number of lines in which the building is computed. The picture is then enlarged to the panel, while text and display are always drawn at full sharpness. A preset therefore costs about the same on every screen, and **Render scale** follows from it.

| | Low | Medium | High | Ultra |
|---|---|---|---|---|
| Lines computed | 760 | 700 | 800 | 1080 |
| on a 3024 x 1898 picture | 40 % | 37 % | 42 % | 57 % |
| Enlarged with | MetalFX Spatial | MetalFX Temporal | MetalFX Temporal | MetalFX Temporal |
| Anti-aliasing | FXAA | temporal | temporal | temporal |
| Textures | Medium | High | High | Ultra |
| Shadows | Low | Medium | High | Ultra |
| Lighting | Low | Medium, haze in the air | High | Ultra, plus light thrown back by people, doors and the flashlight |
| Reflections | Low, none in screen space | Medium | High | Ultra |
| Contact shading | off | Low | High | Ultra |
| Effects | Low | Medium | High | Ultra |
| Image processing | Low | Low | High | High |

Low computes more lines than Medium because its simpler enlargement cannot add detail from earlier pictures.

**Custom** appears by itself as soon as one of these options is changed. Nothing is lost: choosing a preset again restores all of them.

## Measured

MacBook Pro 14", Apple M5 with 10 GPU cores, 24 GB, macOS 26.2, full screen at 3024 x 1898 (the whole panel below the camera housing), frame limit and vertical sync off so that the reserve shows. *Walk* leads through every room of the building; *fight* is a battle against 12 opponents. "1 % low" is the average of the slowest hundredth of all frames.

| Average fps / 1 % low | Medium, walk | Medium, fight | High, walk | High, fight |
|---|---|---|---|---|
| THE RESIDENCE | 96 / 67 | 98 / 71 | 82 / 56 | 96 / 71 |
| WARD 17 | 106 / 67 | 92 / 46 | 98 / 62 | 81 / 50 |
| LEVEL 38 | 97 / 74 | 84 / 65 | 89 / 47 | 79 / 59 |

| Quality measurement in the game (LEVEL 38) | Low | Medium | High | Ultra |
|---|---|---|---|---|
| Average fps | 118 | 88 | 79 | 30 |
| Median frame time | 7.7 ms | 11.2 ms | 12.5 ms | 32.9 ms |

**Medium** averages 84 to 106 in all three buildings and stays above 60 in nearly every frame. Only in the largest fights of WARD 17 the slowest hundredth of the frames takes 19 to 22 ms, a barely visible hesitation. **High** averages 79 to 98 as well, but its slowest frames fall to about 50 in LEVEL 38 and WARD 17; choose it if you prefer the richer picture and accept that. On an ordinary 1920 x 1080 display the enlargement costs less and the game proposes **High**: 94 / 50 and 82 / 50 in LEVEL 38, 139 / 88 and 139 / 86 in WARD 17. **Ultra** is meant for screenshots and future machines; on this Mac it runs at about 30.

The table was taken with nothing else drawing on the graphics chip. Most of it was taken a few hours before the last improvement, which made gun smoke cheaper, so the fights are rather too low than too high; the fight in WARD 17 on High was measured on a 3840 x 2160 picture with the same number of computed lines. A renderer working in the background took three quarters of the chip in one of our tests, and the frame rate fell from about 100 to 13.

Memory: about 2.5 to 2.7 GB for the graphics chip and 0.5 GB for the game itself. Loading a building takes 1 to 2 seconds once its materials are prepared.

The recommendation takes the median frame time at the camera points of LEVEL 38, the most demanding building, adds 45 % for the slowest moments of a fight, and proposes the best preset that still stays below 16.7 ms.

## If it is not smooth enough

Change one thing at a time, in this order. The savings were measured on Medium in LEVEL 38, where one frame takes 11.2 ms.

| Step | What it costs in the picture | Saves |
|---|---|---|
| 1. **Upscaling**: MetalFX Spatial instead of Temporal | edges a little rougher | 2.1 ms |
| 2. **Image processing**: Off | no grain, no lens, no soft light around lamps | 1.8 ms |
| 3. **Render scale**: every 5 points | softer | 1.5 ms |
| 4. **Textures** and **Shadows**: Low | flatter surfaces, harder shadows | 0.7 and 0.6 ms |
| 5. Close programs that use the graphics chip | none | depends: a renderer in the background can halve the speed and more |

34 % is the lowest render scale. Reflections, contact shading and lighting made no measurable difference on Medium; lowering them costs beauty and gains nothing.

**With speed to spare** on a display above 60 Hz: set the frame limit to 120 and use the Low preset, or stay at 60 and raise the render scale.

**First start.** After the installation macOS translates the materials for your graphics chip once. The very first start therefore takes a minute or two before the menu appears, the first quality measurement about two minutes, and every building about a minute when you enter it for the first time. Later starts reach the menu in about 3 seconds.

## Picture settings that cost nothing

Brightness and gamma are free. Set brightness so that the darkest corner is only just readable. The three camera styles change the look and hardly the speed: *Tactical* is clean, *Cinematic* adds grain and focus, *Body camera* bends the picture.

---

# 畫質指南

## 一分鐘版

- 第一次啟動時選「**立即測試**」，再選「**套用建議**」。在製作這款遊戲的 Mac（14 吋 MacBook Pro，Apple M5（10 核心 GPU），24 GB 記憶體，macOS 26.2）上，建議結果是「**中**」。
- 幀率上限維持 **60**，垂直同步維持**開啟**。穩定的畫面比忽高忽低的數字更順，機身也更安靜。
- 請接上電源。macOS 的「低耗電模式」會讓顯示晶片變慢。

## 畫質等級決定什麼

每個等級固定的是 3D 畫面實際運算的行數，再放大到螢幕解析度；文字與介面則一律以原生解析度繪製。因此同一個等級在不同螢幕上的負擔相近，「**算繪比例**」會自動換算。

| | 低 | 中 | 高 | 極高 |
|---|---|---|---|---|
| 運算行數 | 760 | 700 | 800 | 1080 |
| 在 3024 x 1898 畫面上 | 40 % | 37 % | 42 % | 57 % |
| 升頻方式 | MetalFX 空間升頻 | MetalFX 時序升頻 | MetalFX 時序升頻 | MetalFX 時序升頻 |
| 反鋸齒 | FXAA | 時序反鋸齒 | 時序反鋸齒 | 時序反鋸齒 |
| 材質 | 中 | 高 | 高 | 極高 |
| 陰影 | 低 | 中 | 高 | 極高 |
| 光照 | 低 | 中，加上空氣中的霧氣 | 高 | 極高，再加上人物、門與手電筒的反射光 |
| 反射 | 低，不含螢幕空間反射 | 中 | 高 | 極高 |
| 環境光遮蔽 | 關 | 低 | 高 | 極高 |
| 特效 | 低 | 中 | 高 | 極高 |
| 後製處理 | 低 | 低 | 高 | 高 |

「低」的運算行數比「中」多，是因為它的升頻方式較簡單，無法從前幾幀的畫面補回細節。

只要改動其中一項，等級就會自動變成「**自訂**」。重新選擇任何一個等級，所有項目都會恢復。

## 實測結果

14 吋 MacBook Pro，Apple M5（10 核心 GPU），24 GB 記憶體，macOS 26.2，全螢幕 3024 x 1898（瀏海下方的整個面板），關閉幀率上限與垂直同步，以便看出餘裕。「步行」會走過建築中的每個房間；「交火」是與 12 名敵人的戰鬥。「最低 1 %」是最慢的百分之一幀的平均值。

| 平均 fps／最低 1 % | 中，步行 | 中，交火 | 高，步行 | 高，交火 |
|---|---|---|---|---|
| 私邸 | 96 / 67 | 98 / 71 | 82 / 56 | 96 / 71 |
| 第十七病區 | 106 / 67 | 92 / 46 | 98 / 62 | 81 / 50 |
| 三十八樓 | 97 / 74 | 84 / 65 | 89 / 47 | 79 / 59 |

| 遊戲內的畫質測試（三十八樓） | 低 | 中 | 高 | 極高 |
|---|---|---|---|---|
| 平均 fps | 118 | 88 | 79 | 30 |
| 每幀時間中位數 | 7.7 ms | 11.2 ms | 12.5 ms | 32.9 ms |

「**中**」在三棟建築的平均值為 84 到 106，幾乎每一幀都高於 60。只有第十七病區規模最大的交火中，最慢的百分之一幀需要 19 到 22 毫秒，幾乎察覺不到。「**高**」的平均值也有 79 到 98，但在三十八樓與第十七病區，最慢的幀會降到 50 左右；如果你偏好更細緻的畫面，也能接受這一點，就選它。在一般的 1920 x 1080 螢幕上，放大的負擔較小，遊戲會建議「**高**」：三十八樓為 94 / 50 與 82 / 50，第十七病區為 139 / 88 與 139 / 86。「**極高**」適合拍攝截圖，或留給未來的機器，在這台 Mac 上大約 30。

表中數值量測時，沒有其他程式使用顯示晶片。其中多數是在最後一次改良（降低槍口煙霧的負擔）之前幾小時測得，因此交火的數值只會偏低；第十七病區「高」的交火是在 3840 x 2160 的畫面上、以相同的運算行數測得。我們有一次測試時，背景中的算圖軟體佔用了四分之三的顯示晶片，幀率就從大約 100 掉到 13。

記憶體：顯示晶片約 2.5 到 2.7 GB，遊戲本身約 0.5 GB。材質準備完成後，載入一棟建築約需 1 到 2 秒。

自動建議的算法：在負擔最重的三十八樓，於各個拍攝點量測每幀時間的中位數，再加上 45 % 作為交火中最慢時刻的餘裕，選出仍低於 16.7 毫秒的最高等級。

## 還是不夠順的話

一次只改一項，依照下列順序。節省的時間是在三十八樓以「中」實測的結果，當時每幀需要 11.2 毫秒。

| 步驟 | 畫面上的代價 | 每幀節省 |
|---|---|---|
| 1. **升頻方式**：由 MetalFX 時序升頻改為空間升頻 | 邊緣稍微粗糙 | 2.1 ms |
| 2. **後製處理**：關 | 沒有顆粒、鏡頭效果與燈光的柔光 | 1.8 ms |
| 3. **算繪比例**：每 5 個百分點 | 畫面較柔 | 1.5 ms |
| 4. **材質**與**陰影**：低 | 表面較平、陰影較硬 | 0.7 與 0.6 ms |
| 5. 關閉其他使用顯示晶片的程式 | 無 | 視情況而定：背景中的算圖軟體可能讓速度掉到一半以下 |

算繪比例最低為 34 %。在「中」之下，反射、環境光遮蔽與光照的差別小到量測不出來，降低它們只會犧牲畫面。

**速度有餘裕，而且螢幕超過 60 Hz 時**：可以把幀率上限改為 120 並使用「低」；或維持 60，把算繪比例調高。

**第一次啟動**　安裝之後，macOS 需要為你的顯示晶片編譯一次材質。因此第一次啟動要一到兩分鐘才會出現主選單，第一次畫質測試約需兩分鐘，每棟建築第一次進入時也約需一分鐘。之後啟動約 3 秒就到主選單。

## 不影響速度的設定

亮度與伽瑪值不影響速度。亮度調到最暗的角落勉強看得清楚即可。三種鏡頭風格改變的是畫面的味道，幾乎不影響速度：「戰術」乾淨清楚，「電影」有顆粒與景深，「密錄器」會讓畫面變形。

---

## How to repeat the measurement / 如何重新量測

- In the game / 遊戲內：Settings, Graphics, **Measure this Mac**｜「設定」→「畫面」→「測試這台 Mac」
- Development / 開發環境：`tools/gd perf -t 170 -- --fullscreen -- --qa=perf --map=residence --preset=high`, also with `ward17` and `level38`
- Cost of single options / 個別選項的負擔：`game/qa/tools/ui_native.gd` with `--ablate`
