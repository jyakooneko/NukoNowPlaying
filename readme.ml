NNP/NukoNowPlaying

このアプリの使用で何かあっても責任は負いません
最低限1.2.と2.2.と3.を読めば動きます
動かなかったら他を読んでください

0.できること
･Chromeで開いているSoundCloudで再生中の曲の情報（曲名/アーティスト名/アートワーク）をChrome拡張機能で取得
･Macのデスクトップ上にウィジェット風ウインドウをリアルタイム表示

1.Chrome拡張機能のセッティング（soundcloud-widget）
1.1.役割: 
･SoundCloudのDOM（画面構造）から現在再生中の楽曲情報を取得
･ローカルサーバー（[http://127.0.0.1:8765/track](http://127.0.0.1:8765/track)）へHTTP POST送信

1.2.インストール方法:
･macbookの本体設定「プライバシーとセキュリティ」を開く
･「ローカルネットワーク」から「Google Chrome」をON、あれば「Google Chrome support」もON。何も表示されない時はこれが原因であることがある
･Chromeで chrome://extensions/ を開く
･右上の「デベロッパーモード」をオン
･「パッケージ化されていない拡張機能を読み込む」から拡張機能フォルダ（soundcloud-widget）を選択
･「詳細」を開き、「以下のサイトで自動的にアクセスを許可する」で、「https://soundcloud.com/*」「http://localhost:8765/*」「http://127.0.0.1:8765/*」あたりを許可しておく。使うポートが違うならそれを許可する

1.3.主要な挙動･仕様:
1.3.1.content.js
･DOM監視（MutationObserver および 1秒ごとの定期チェック）
･曲変更/再生状態の切り替え検知
1.3.2.service-worker.js
･アートワーク画像の取得（OGP og:image のスクレイピング･t500x500 への高解像度化変換）
･macOSアプリに送信
※このため、SoundCloud側の仕様変更により情報取得ができなくなる可能性あり

2.Xcodeのセッティング(NukoNowPlaying)
2.1.役割:
･ローカルHTTPサーバーを起動して拡張機能からのデータを受信
･デスクトップ上にフローティングウィジェット風ウインドウを表示

2.2.ビルド手順:
･Xcodeで、macOSのAppプロジェクトを作成
･Product Name:NukoNowPlaying Interface:SwiftUI Language:Swift Identifierは適当に設定して良い
･ContentView.swiftは削除して良い
･NukoNowPlayingに入っているswiftファイルを入れる
･NukoNowPlaying→Turgetsから、AppSandboxを見つける。見つからない場合は+Capabillityから追加
･AppSandboxのNetworkのチェックボックス、「Incoming Connectioons(server)」と「Outgoing Connections(Client)」をオンにする。曲名は取得できるがジャケットが取得できない時はこれが原因であることがある

2.3.アプリの特徴･機能:
2.3.1.ローカルサーバー機能 (LocalServer.swift): 
･NWListener (Network.framework) を用いて、127.0.0.1:8765 で通信を受信
･CORS / Private Network Access に対応するヘッダーを出力

2.3.2.フローティング表示 (AppDelegate.swift / WidgetView.swift):
･透明なウィンドウ、常に前面表示（.floating）、全Space（デスクトップ）共有など表示面
･Dockアイコン非表示（.accessory アプリとしてバックグラウンド動作）
･背景ドラッグで移動可能
･アスペクト比 8:3 で拡大拡小
･背景ぼかし

2.3.3.ログイン時自動起動: 
･SMAppService.mainApp を使用して、Mac起動時に自動でアプリを立ち上げる

2.3.4.右クリックメニュー
･ウィジェット上で右クリックすると「SoundCloudで開く」「終了」を選択可能

3.使い方
･拡張機能が動いているか確かめる
･お好みで、Xcodeをrunするなり、.appにしてから開くなりする
･SoundCloudを開いて曲を再生
･動きます

4.動かなかった時
ポート番号: 
･デフォルトは 8765
･ポートバインディングに失敗する場合は、service-worker.js（manifest.json）と LocalServer.swift の両方のポート指定を揃えて変更する

アートワークの読み込み（User-Agent）:
･macOSアプリ側の画像取得時（ArtworkImageLoader）SoundCloud CDNからの403エラー等を防ぐため、User-Agent および Referer (https://soundcloud.com/) のヘッダーを付与してリクエストを実行している

動作順序: 
･先にMacアプリを起動（サーバー待機状態）してから、ブラウザでSoundCloudを開いて再生を開始する
