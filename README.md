# DEAD ANGLE 死角

> 你永遠無法看見房間的全貌。 / You never see the entire room.

![THE RESIDENCE 私邸](docs/screenshots/residence.jpg)

單人室內戰術射擊遊戲，寫實風格，慢節奏，靠觀察和聆聽行動。三棟建築、三種任務、五種難度、五把虛構武器，繁體中文與英文介面。

**這是未完成的預覽版（0.9.0）。** 可以由頭玩到尾，但仍有粗糙的地方。

## 下載與開啟

到 [Releases](../../releases/latest) 下載你電腦用的檔案：

| 電腦 | 檔案 |
|---|---|
| **Mac**：Apple 晶片（M1 或更新），macOS 14 或以上 | `DEAD-ANGLE-0.9.0-mac.zip` |
| **Windows** 10 或 11，64 位元，最好有獨立顯示卡 | `DEAD-ANGLE-0.9.0-windows.zip` |

**Windows 版未在真正的 Windows 電腦上測試過。** 遊戲是在 Mac 上製作的，Windows 版只用模擬方法檢查過。開不到或畫面有錯，請在 [Issues](../../issues) 告訴我們。

**Mac：**

1. 按兩下解壓，再按兩下 `DEAD ANGLE`。macOS 會說無法驗證開發者，因為這個遊戲沒有向 Apple 付費登記。先按「完成」。
2. 打開「系統設定」→「隱私權與安全性」（香港版叫「私隱與保安」），向下捲動，按「強制打開」（香港版「強制開啟」），再確認一次。之後按兩下就可以開。

**Windows：**

1. 先把整個 zip 解壓縮，`DEAD ANGLE.exe` 和 `DEAD ANGLE.pck` 要放在同一個資料夾。
2. 按兩下 `DEAD ANGLE.exe`。出現「Windows 已保護您的電腦」時，按「其他資訊」，再按「仍要執行」，因為這個遊戲沒有付費簽署。
3. 連按五次 Shift 時，Windows 會問要不要開「相黏鍵」。在那個視窗關掉這個快速鍵，或者在遊戲設定裡把「快速移動」改成別的鍵。結束遊戲用主選單或 Alt + F4。

**第一次啟動要準備畫面資料，可能要等一至數分鐘**，請不要強制結束。之後就快了。

建議先玩「訓練」，學會全部操作。速度不夠時，在「設定 → 畫面」選「中」或「低」。

## 操作

| 按鍵 | 動作 | 按鍵 | 動作 |
|---|---|---|---|
| W A S D | 移動 | 滑鼠左鍵 | 射擊 |
| 滑鼠 | 轉動視角 | 滑鼠右鍵 | 瞄準 |
| Shift | 快速移動 | R | 換彈 |
| Ctrl | 蹲下 | F | 開門、互動（按住就慢慢推門） |
| Q / E | 探頭 | G | 使用戰術裝備 |
| 空白鍵 | 翻越 | T | 手電筒 |
| 1 / 2 | 換武器 | Tab | 任務資訊 |

[完整操作表](docs/manual/CONTROLS.md)・[玩家手冊](docs/manual/MANUAL_zh-TW.md)・[畫質指南](docs/GRAPHICS_GUIDE.md)

| | |
|---|---|
| ![私邸](docs/screenshots/residence_courtyard.jpg) | ![第十七病區](docs/screenshots/ward17.jpg) |
| ![第十七病區](docs/screenshots/ward17_theatre.jpg) | ![三十八樓](docs/screenshots/level38.jpg) |
| ![三十八樓](docs/screenshots/level38_board.jpg) | 全部畫面來自這個預覽版。 / All pictures were taken in this preview. |

## 還未完成的部分

- 私邸和三十八樓的一些擺設、燈光、招牌會再更新。
- 有些聲音只用儀器測量過，未有人仔細聽過；敵人的說話以字幕表示。
- 完整清單在[已知問題](docs/KNOWN_ISSUES.md)。

玩過之後覺得哪裡奇怪、太難或太易，歡迎在 [Issues](../../issues) 留言。

## 素材與授權

外來的素材全部可以合法重新發佈，來源和授權逐項列在 [docs/ASSETS.md](docs/ASSETS.md)，授權全文在 [docs/licenses](docs/licenses)，遊戲裡的「製作與授權」也看得到。遊戲用 [Godot Engine](https://godotengine.org) 製作。程式和自製素材未附開源授權，版權屬作者所有。建築、人物、公司與武器全部虛構。

## 自己建置

需要 Godot 4.8。見 [docs/REBUILDING.md](docs/REBUILDING.md) 和 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

---

## In English

A slow, tense, realistic indoor shooter for one player. Three buildings, three kinds of mission, five difficulties, five invented weapons, English and Traditional Chinese. **This is an unfinished preview (0.9.0).** It can be played from start to end, with rough edges.

Download the file for your computer from [Releases](../../releases/latest):

- **Mac** with Apple silicon (M1 or newer), macOS 14 or later: `DEAD-ANGLE-0.9.0-mac.zip`. Unpack it and double-click `DEAD ANGLE`. macOS says that it cannot verify the developer, because the game is not registered with Apple. Choose *Done*, open *System Settings → Privacy & Security*, scroll down, click *Open Anyway* and confirm. From then on a double-click is enough.
- **Windows** 10 or 11, 64 bit, preferably with a separate graphics card: `DEAD-ANGLE-0.9.0-windows.zip`. Unpack the whole zip, then start `DEAD ANGLE.exe`. If *Windows protected your PC* appears, choose *More info*, then *Run anyway*. Pressing Shift five times opens the Windows question about Sticky Keys; switch that shortcut off there, or put moving fast on another key. **This version has not been tested on a real Windows computer**; please report problems under [Issues](../../issues).

**The first start prepares the graphics and can take from one to several minutes.** Please do not force it to quit. Later starts are quick.

Start with *Training*. If the game is slow, choose *Medium* or *Low* under *Settings → Graphics*. [All keys](docs/manual/CONTROLS.md), [graphics guide](docs/GRAPHICS_GUIDE.md), [known issues](docs/KNOWN_ISSUES.md).

Everything from outside may be redistributed; sources and licences are listed in [docs/ASSETS.md](docs/ASSETS.md) and [docs/licenses](docs/licenses). Made with [Godot Engine](https://godotengine.org). The code and the self-made material carry no open-source licence; all rights remain with the author. All buildings, people, companies and weapons are invented.
