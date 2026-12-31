# Known issues / 已知問題

As of the preview 0.9.0 (31 December 2026). Nothing here stops a mission from being played to its end. 以下問題都不會讓任務無法完成。

## Not finished in this preview / 預覽版還未完成的部分

- In THE RESIDENCE some window panes reflect the sky instead of the room. In LEVEL 38 a few signs, lift panels and lamps are still the old ones. 私邸有些玻璃照出天空而不是室內；三十八樓有些指示牌、電梯面板和燈仍是舊版。
- In WARD 17 round dials are invisible, so the clocks have no hands or numbers, and some hanging signs point the wrong way. 第十七病區的圓形錶面看不見，所以時鐘沒有數字；走廊有些吊牌指錯方向。
- Badly wounded, your own breathing can cut off a cry of pain. Outdoors you can hear dripping water from inside the building. 重傷時，自己的呼吸聲會切斷痛呼；站在室外會聽到屋內的滴水聲。
- With the interface at 140 % the explanation of two options is cut off at the bottom. 介面放大到 140 % 時，兩個選項的說明底部被切掉。
- The difficulty has been changed since it was last measured. 難度在最後一次測試之後又改過。

## What nobody could judge without a person / 需要由人來判斷

- **Sound has been measured, never listened to.** Loudness, dynamics, direction, muffling behind doors and the reverberation of every room were checked with measuring tools, not by ear. The layered and synthetic sounds are the first candidates for a second look: bullets passing by, ricochets, the server room, creaking.
- **Aiming and movement have been tested by programs, not by hands.** Base sensitivity, sway, recoil and head movement are measured and consistent; whether they feel right on your mouse is yours to say. Everything can be adjusted under Settings → Controls and Camera.
- **Holding Ctrl and firing** was repaired on the last day: the engine reports that pair as a right click on a Mac. The repair is proven with simulated buttons. Please try it once with your own mouse: crouch with Ctrl held down, then fire.
- **The mood** (tension, darkness, how lonely the hospital feels) cannot be measured at all.
- 聲音只用儀器測量過，沒有人實際聽過；瞄準與移動的手感也只由程式測試過，需要由你判斷。請試一次「按住 Ctrl 同時按左鍵射擊」：這一項是最後一天才修好的，只用模擬訊號驗證過。

## Performance / 效能

- **The very first start is slow.** The graphics driver translates about two thousand shader variants once. On a new Mac, or after a large macOS update, expect from one to several minutes before the menu and up to one minute more the first time a building is entered. The screen shows the progress.
- **High does not hold 60 fps in every moment at the full resolution of the panel.** On a MacBook Pro with M5 the game recommends Medium.
- **Other programs that use the graphics chip** (rendering, video export) slow the game down more than any setting does.
- 第一次啟動需要較長時間準備圖形資料；在內建螢幕的原生解析度下，「高」無法在每一刻都維持 60 fps，因此遊戲建議使用「中」。

## Picture / 畫面

- Mirrors show the room, but neither you nor other people. Black window panes at night do the same.
- There is no body to see when you look down, and you cast no shadow of your own.
- Doors are not part of the baked light: light that was calculated for an open passage does not disappear when somebody closes the door.
- On stairs a foot can sink a little into a step or float for a moment, mostly on the way down.
- In one moment of the reload of KITE C and LODE P9 the left forearm of an opponent passes through the edge of the vest.
- Curtains in the hospital hang in fixed folds; only those that can be opened move.

## Sound / 聲音

- Opponents speak in subtitles. Their voices are breaths, short calls and radio clicks, because no free recording of believable speech existed and an artificial voice would have broken the mood.
- Headphone mode widens the picture and darkens what is behind you. It is not a full three-dimensional headphone model.

## Mouse and keyboard / 滑鼠與鍵盤

- The acceleration of the pointer belongs to macOS and also acts in the game; the engine cannot read the bare movement of the mouse. It can be switched off in System Settings → Mouse → Advanced → Pointer acceleration.
- If several input methods are installed, macOS uses Ctrl + Space to change between them and keeps the keys for itself. Climbing while Ctrl is held then does nothing. Change that shortcut in System Settings → Keyboard, or put crouching on another key.
- 指標加速由 macOS 控制，也會影響遊戲；可以在「系統設定」→「滑鼠」→「進階」關閉。安裝了多種輸入法時，Ctrl + 空白鍵會被 macOS 用來切換輸入法，按住 Ctrl 時就無法翻越；可以更改該快速鍵，或把蹲下改成別的鍵。

## System / 系統

- The app takes about 1.9 GB. Around 300 MB of that are textures in a second format which a Mac with Apple silicon does not use; the engine packs both.
- The game is not registered with Apple or signed for Windows. macOS therefore asks once for permission (System Settings → Privacy & Security → Open Anyway), Windows shows a warning (More info → Run anyway).
- Mac: Apple silicon only, macOS 14 or newer.
- Windows: 64 bit only. This version has not been tested on a real Windows computer. If it fails, the file `%APPDATA%\DEAD ANGLE\logs\godot.log` tells why. Windows 版未在真正的 Windows 電腦上測試過；開不到時，請把上面這個紀錄檔傳給我們。
- macOS stops drawing a window that is completely covered by another one. That is by design of the system; the game pauses when it loses the focus.
- When the game closes, its log can mention a few objects that were released late. It has no effect.
