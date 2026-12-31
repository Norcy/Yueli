# 月历 · Yueli

可能是这个世界上设计最简洁的 Mac 日历软件。

**[下载月历 ↓](https://github.com/Norcy/Yueli/releases/latest)** · macOS 13 及以上 · Apple 芯片和 Intel

<img src="docs/month.png" width="300" alt="月历展开时的样子，春节和补班日期一目了然">

- **极简页面**　菜单栏只显示今天几号，点开就是整个月。
- **极简交互**　左右箭头翻月，中间圆点回到今天。点年月，滚动跳到想看的那个月。
- **节日与调休**　节名写在日期下方，放假和补班用「休」「班」标出。
- **农历可选**　右击开启，每格显示农历或节气，悬停可看完整农历日期。

## 本地构建

在仓库根目录运行 `bash build.sh`。需要 Swift 6，生成的通用应用位于 `build/月历.app`。
本地构建使用钥匙串中的 `Apple Development` 签名身份。GitHub Actions 发布包沿用临时签名。
