# CFC — App Store 上架资料 & 全流程

> Bundle ID: `org.cimbar.cfc-ios` ｜ Team: 见本地 `team.env`（不入库）
> 用途：用手机摄像头扫描屏幕上的 cimbar 彩色条码，离线还原传输的文件。

---

## 0. 已完成的代码/配置改动（上架相关）
- [x] `Info.plist` 加 `ITSAppUsesNonExemptEncryption = false`（跳过加密问答，本 app 只用压缩/纠错，非加密）
- [x] `Info.plist` 完善 `NSCameraUsageDescription`（说明相机仅本地解码、不上传）
- [x] 实现原本为空的「Send」按钮 → 打开 `https://cimbar.org`（避免“占位功能”被拒）
- [x] 移除调试日志/临时 dump
- [x] AppIcon 1024 已就位（Xcode 自动生成各尺寸）
- [x] 隐私政策网页：`docs/privacy-policy.html`

---

## 1. App Store Connect 文案（可直接粘贴）

**App 名称 (Name, ≤30 字符)**
`CFC – Camera File Copy`

**副标题 (Subtitle, ≤30 字符)**
`Scan barcodes, get files`

**主分类 / 次分类**：Utilities / Productivity

**关键词 (Keywords, ≤100 字符，逗号分隔，不要加空格)**
`cimbar,barcode,qr,file transfer,offline,airgap,camera,scan,color code,data`

**宣传文本 (Promotional Text, ≤170 字符，可随时改)**
`Transfer files with just a screen and a camera — no internet, no cable, no Bluetooth. Point, scan, done.`

**描述 (Description)**
```
CFC turns any screen and your iPhone camera into a one-way file transfer link — no
internet, no Bluetooth, no cable required.

Open cimbar.org on a computer, drop in a file, and it displays an animated color
barcode (cimbar). Point CFC at the screen and the file is reconstructed on your
phone, frame by frame, using fountain codes and error correction — even if some
frames are missed or blurry.

• Fully offline — data travels through the camera lens only
• Nothing is uploaded; camera frames are processed on-device and never stored
• Resilient: out-of-order, missing, or corrupted frames are tolerated
• Received files are saved locally and accessible via the Files app

Great for moving files across an air gap, between devices that can't pair, or just
as a fun demonstration of optical data transfer.

The encoder runs in any browser at cimbar.org. CFC is the receiver.
```

**What's New (首版可写)**
`First release. Scan animated cimbar barcodes to receive files completely offline.`

**Support URL（必填）**：`https://github.com/sz3/cfc`（或你自己的页面）
**Marketing URL（可选）**：`https://cimbar.org`
**隐私政策 URL（必填）**：托管后的 `privacy-policy.html` 地址（见第 4 节）

---

## 2. App 隐私「营养标签」(App Privacy) 答案
在 App Store Connect → App Privacy 里：

- **Data Collection**：选 **“No, we do not collect data from this app.”**
  （本 app 无账号、无分析、无三方 SDK、相机帧只在本地处理）
- 因此不需要逐项配置数据类型。

## 3. 年龄分级 (Age Rating) 问卷
全部选 **None / 无**（无暴力、无成人内容、无赌博等）→ 结果通常为 **4+**。

## 4. 出口合规 (Export Compliance)
已在 Info.plist 声明 `ITSAppUsesNonExemptEncryption = false`，提交构建时不会再追问。
（理由：仅 zstd 压缩 + Reed-Solomon 纠错 + fountain 码，不属于受管制加密。）

---

## 5. 截图要求（Screenshots）

App Store **至少要传一组 iPhone 6.7"/6.9" 竖屏截图**（其余尺寸可由它缩放，但建议也传 6.5"）。

**必需尺寸（竖屏，像素）**
| 机型代表 | 尺寸 | 状态 |
|---|---|---|
| 6.9" (iPhone 16 Pro Max / 15 Pro Max) | 1320 × 2868 | 推荐主传 |
| 6.5" (iPhone 11 Pro Max / XS Max) | 1242 × 2688 | 建议补 |
| 每个尺寸 3–5 张 | | |

**怎么拍**
1. 真机运行 app，进入各界面。
2. 按 **侧边电源键 + 音量上键** 截图（截出来就是该机型的标准像素，直接能传）。
3. 或在 Xcode → Window → Devices and Simulators → 选模拟器对应机型截图。

**建议拍这 4 张（按顺序）**
1. **扫码主界面**：取景框对着一个 cimbar 码（最好正在变绿/解码中），体现核心功能。
2. **接收成功**：顶部“File received”绿条 + 文件计数。
3. **文件列表**（FilesListView）：展示收到的文件。
4. **编码端示意**：cimbar.org 在电脑屏幕上显示码 + 手机在扫（可摆拍），讲清“电脑出码、手机收”。

**截图上的说明文字（可选，做成图注）**
- 「Point at any screen showing a cimbar code」
- 「Files rebuilt on-device, fully offline」
- 「Received files live in the Files app」
- 「Encode at cimbar.org, receive with CFC」

---

## 6. 从注册到上架 全流程

### A. 注册 Apple Developer Program（$99/年）
1. 用你的 Apple ID 打开 https://developer.apple.com/programs/ → Enroll。
2. 选 **Individual（个人）** 或 **Organization（公司，需 D-U-N-S 邓白氏码，先免费申请）**。
3. App 内购买/网页支付 ¥688（中国区）/ $99，等待审核激活（个人通常几小时~1天）。
   - 你已有自己的 Team（ID 存在本地 `team.env`，未入库）；若它已是付费 Team 可跳过；若是免费个人 Team，仍需付费 Enroll 才能上架。

### B. App ID & 签名（Xcode 自动最省事）
1. Xcode → 选中 target → **Signing & Capabilities** → 勾 **Automatically manage signing**，选你的 Team。
2. 它会自动注册 App ID（`org.cimbar.cfc-ios`）和生成 Distribution 证书/描述文件。

### C. 在 App Store Connect 建 App 记录
1. https://appstoreconnect.apple.com → My Apps → **＋ → New App**。
2. 平台 iOS、名称 `CFC – Camera File Copy`、主语言 English、Bundle ID 选 `org.cimbar.cfc-ios`、SKU 随便填唯一串（如 `cfc-ios-001`）。

### D. 打包上传构建
1. Xcode 顶部目标选 **Any iOS Device (arm64)**（不要选模拟器）。
2. 菜单 **Product → Archive**。
3. Archive 完成 → Organizer 窗口 → **Distribute App → App Store Connect → Upload**。
4. 等几分钟~半小时，构建会出现在 App Store Connect 的 TestFlight/构建列表里（处理完才可选）。

### E. 填写商品页 & 提交审核
1. App Store Connect 里把第 1~5 节的文案、截图、隐私政策 URL、隐私标签、年龄分级填好。
2. 在版本页 **选择刚上传的 Build**。
3. 填「App Review Information」：留你的联系邮箱/电话；本 app 无登录，备注：
   `No login required. To test: open https://cimbar.org on a computer, drop in any file, then point the app's camera at the animated barcode on screen to receive the file.`
4. 点 **Add for Review → Submit**。审核一般 1–3 天。

### F. 托管隐私政策网页（拿到 URL）
最简单用 GitHub Pages：
1. 把 `cfc-ios/docs/` 推到一个 GitHub 仓库。
2. 仓库 Settings → Pages → Source 选该分支的 `/docs`。
3. 得到地址形如 `https://<用户名>.github.io/<仓库>/privacy-policy.html` → 填进 App Store Connect 的 Privacy Policy URL。

---

## 7. 上架前自查清单
- [ ] Developer Program 已激活付费
- [ ] 真机能正常扫码、收到正确文件（已验证 ✅）
- [ ] 「Send」按钮可点开 cimbar.org（已实现 ✅）
- [ ] 无调试日志/临时文件写入（已清理 ✅）
- [ ] AppIcon、启动屏正常
- [ ] 截图 ≥1 组 6.7"/6.9"
- [ ] 隐私政策 URL 可访问
- [ ] 隐私标签 = Data Not Collected
- [ ] 出口合规已声明（plist ✅）
- [ ] 描述里说明“需配合 cimbar.org 编码端使用”（避免审核员不懂怎么测）

---

## 8. 中文文案（中国区，如需上架中国区）

> 注意：中国区上架需要 App 备案（ICP）+ 可能要软著，门槛较高。若只想分享给大家，建议优先走「网页版 / 安卓 APK」免费路线（见第 9 节）。

**名称**：`CFC 隔空传文件`
**副标题**：`扫一扫，离线收文件`
**关键词**：`cimbar,条码,二维码,传文件,离线,隔空,摄像头,扫码,彩色码,文件传输`
**宣传文本**：`一块屏幕 + 一个摄像头就能传文件——不联网、不蓝牙、不插线，对准扫一下就好。`
**描述**：
```
CFC 把任意一块屏幕和你的 iPhone 摄像头变成一条单向文件传输通道——不需要网络、
蓝牙或数据线。

在电脑上打开 cimbar.org，拖入一个文件，屏幕会显示一段动态彩色条码（cimbar）。
用 CFC 对准屏幕，文件就会在手机上一帧帧还原出来。即使漏拍、错序或个别帧模糊，
借助喷泉码与纠错也能完整恢复。

· 完全离线——数据只经过摄像头镜头传输
· 不上传任何内容，画面仅在本机处理、不保存
· 抗丢帧/乱序/损坏
· 收到的文件保存在本地，可在「文件」App 中查看

适合在隔离网络间、无法配对的设备间传文件，也是光学数据传输的有趣演示。
编码端在浏览器里打开 cimbar.org 即可，CFC 是接收端。
```

---

## 9. 免费分享方案（不花 $99）

想白嫖+人人能用，按受众选：

### A. 安卓用户 → 直接发 APK（完全免费）
1. 用 Android Studio 打开 `cfc/` 项目 → Build → Build APK(s)。
2. 把生成的 `app-release.apk`（或 debug apk）发给别人，对方允许“未知来源”即可安装。

### B. iOS + 所有人 → 网页接收端（零安装、免费）
原理：cimbar 可编译成 WASM 在浏览器里跑，`web/recv.html` 就是网页接收端。
1. 一次性编译 WASM（需 Docker Desktop 开着）：
   ```
   cd /path/to/libcimbar
   docker run --mount type=bind,source="$(pwd)",target="/usr/src/app" -it emscripten/emsdk:3.1.39 \
     bash /usr/src/app/package-wasm.sh
   ```
   产物里会有 `cimbar_js.js` + `.wasm`，连同 `web/` 一起即可。
2. 免费托管（任选其一）：GitHub Pages / Cloudflare Pages / Netlify，把含 `recv.html` 的目录传上去。
3. 把 `recv.html` 的地址发给大家，手机浏览器打开→授权摄像头→扫码。iOS/安卓都能用。

> 说明：网页版在手机上解码速度/鲁棒性不如原生 app，但胜在零成本、零安装、即点即用。

