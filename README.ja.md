<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Blinders アイコン">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>作業中のウィンドウだけを明るく残します。</b><br>
  集中のための小さな Mac アプリです。前面のウィンドウは明るく、ほかは暗くなります。
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 以降">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="version 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="約 1 MB">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.ko.md">한국어</a> ·
  <b>日本語</b> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-ja.png" width="640" alt="Blinders の設定">
</p>

## なぜ

競走馬の遮眼革のように、今使っているウィンドウだけが明るく、机のほかは静かになります。ほかのウィンドウとデスクトップはそのままです。暗くなるだけです。アカウントも計測もありません。

## 機能

- **集中ディミング。** 前面のウィンドウは明るく、ほかのウィンドウとデスクトップはすべてのディスプレイで暗くなります。シェードはクリックを受け取りません。
- **メニューバーと Dock は明るいままです。** シェードは通常のウィンドウレベルなので、メニューバーと Dock がその上に残ります。
- **暗さ**は 10% から 90%。初期値は 50% です。次の起動で、保存値は 10% 単位で切り捨てます。
- **一時停止**は 10 分または 1 時間です。残り時間は分単位で切り上げ、最短 1 分と表示します。終了すると忘れます。**再開**は途中で終わります。
- **ログイン時に開く**は、アプリを `/Applications` に置いてから使えます。コードはそのフォルダを確認しません。macOS が拒むと、アプリのページにエラーが出ます。
- **メニューバーと Dock.** それぞれ表示・非表示にできます。どちらか一方は残します。両方オフで保存されていたら、両方オンに戻します。
- **デスクトップをクリック**するとシェードが消えます。ウィンドウのない Finder のときです。Finder のウィンドウはほかのウィンドウと同じく明るく残ります。ウィンドウを選び直すとシェードが戻ります。
- **Finder 以外の前面アプリにウィンドウがないとき**は、すべてのディスプレイを暗くします。背面のアプリを、今使っているウィンドウと見なさないためです。
- **大きい前面ウィンドウ。** ディスプレイの面積の 90% を超えて覆うと、そのディスプレイは明るく保ちます。ほかのディスプレイは暗いままです。二つとも該当するときは、Blinders が最初に見たディスプレイだけを明るく保ちます。
- **アクセシビリティ。** 許可するまで暗くしません。画面収録は使いません。オフのまま起動すると設定が開きます。
- **起動中のコピーは一つ。** もう一度開くと、すでに動いている Blinders の設定が開きます。

## ダウンロード

1. [Releases](../../releases) から `Blinders-0.1.2.zip` をダウンロードします。
2. 解凍して `Blinders.app` を `/Applications` に移動します。
3. アプリを右クリックして **開く** を二度選びます。まだ公証されていないため、初回だけこの操作が必要です。
4. **システム設定 → プライバシーとセキュリティ → アクセシビリティ** で Blinders をオンにします。オンなのに暗くならないときは、一度オフにしてからオンにします。

Dock アイコンは、明るい半分と暗い半分に分かれたウィンドウです。Dock アイコンかメニューバーの **B** で設定が開きます。

## ビルド

Swift tools 5.9、macOS 14 以降。

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` はリリースビルドを作り、`Info.plist` と `Resources/AppIcon.icns` を入れて `build/Blinders.app` にし、`com.joonit.blinders` としてアドホック署名します。環境変数は読みません。

ビルドし直すと署名が変わるため、アクセシビリティをオフにしてからオンにし直してください。

```bash
swift test
swift run Blinders --self-check
```

`swift test` はウィンドウを開かずにディミングの規則だけを確認します。`--self-check` は前面アプリをシェードの対象にどう写すかだけを確認して終了します。アクセシビリティは求めません。

ソースの配置: [docs/structure.md](docs/structure.md)。

## ライセンス

[MIT](LICENSE) © 2026 Joonit
