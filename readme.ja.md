# ServicesManager

[English](README.md) | 日本語

`~/Library/Services` 内の Automator ワークフローファイル（`.workflow`）を管理するための、小さな macOS アプリ。

- バージョン: 1.0
- バンドルID: `com.cocolog-nifty.quicktimer.ServicesManager`
- ビルドすると `ServicesManager.app` ができる
- ライセンス: CC0 1.0（パブリックドメイン）

---

## ⚠️ このアプリは Gemini が作りました

**アプリアイコンを除き、ソースコードも、この README も、すべて AI の Gemini（Google）が書いたものです。**
作者（人間）は、仕様を決めて、実機で動作確認をして、不具合の報告をしました。コードを書いたのはすべて Gemini です。

- 作成時のモデル: Gemini 3 Flash
- Gemini は、このアプリをビルドも実行もできない環境でコードを書きました。ビルドと動作確認は、すべて作者の Mac での手作業です。
- そのため、バグがあるかもしれません。使うときは、自己責任でお願いします。

---

## なんのためのアプリ?

macOS のサービス（クイックアクション）としてインストールされた `.workflow` バンドルは、`~/Library/Services` に保存されます。ワークフローが増えてきたとき、削除せずに一時的に無効化（停止）したり、元に戻したりする標準機能はありません。

macOS のフォント退避フォルダ（`Fonts (Removed)`）の慣習にならい、このアプリでは以下の2つのフォルダ間でワークフローを移動して管理します。

- **稼働中:** `~/Library/Services`
- **停止中:** `~/Library/Services (Removed)`

## できること

| 機能・表示 | 動き |
|---|---|
| **ワークフロー一覧表示** | `~/Library/Services` と `~/Library/Services (Removed)` 内の `.workflow`（拡張子の大文字・小文字不問）を精査し、名前順で一覧表示する |
| **アイコン表示** | `Contents/Resources/workflowCustomImage.icns` があればそれを表示し、なければ標準の Automator サービスアイコンを表示する |
| **バージョン表示** | `Contents/Info.plist` の `CFBundleVersion`（Bundle version）を表示する（存在しない場合は `-`） |
| **複数選択** | `⌘` キーや `Shift` キーを使って複数のワークフローを同時に選択できる |
| **停止** | 選択した「稼働中」のワークフローを `~/Library/Services (Removed)` へ移動する（すでに「停止中」の項目は無視する） |
| **ロード** | 選択した「停止中」のワークフローを `~/Library/Services` へ戻す（すでに「稼働中」の項目は無視する） |
| **ゴミ箱** | 選択したワークフローを、確認ダイアログなしで即座にゴミ箱へ移動する |
| **フォルダを開く** | `~/Library/Services` を Finder で開く |

- **同名ファイルの自動リネーム:** 「停止」または「ロード」の移動先に同名の `.workflow` がすでに存在する場合、macOS 標準形式のスペース連番（例: `SomeWorkflow 2.workflow`）を付けて移動します。
- **フォルダの自動作成:** `~/Library/Services` や `~/Library/Services (Removed)` が存在しない場合は、起動時や操作時に自動で作成します。

## 動作環境

- macOS 27 以降（Apple Silicon 前提。過去の OS バージョンとの下位互換は考慮していません）
- ビルドには Xcode が必要です

## ビルド方法

1. このリポジトリの Xcode プロジェクトを開く
2. **Signing & Capabilities** で **App Sandbox** を削除（無効化）する（`~/Library/Services` および `~/Library/Services (Removed)` への読み書き・移動を行うため）
3. Signing は **Sign to Run Locally**（ad-hoc 署名）のまま、`⌘R` でビルド・実行する
4. できた `ServicesManager.app` を `/Applications` などの任意の場所に置いて使う

Apple Developer Program への登録はいりません。自分の Mac でビルドして使う前提です。

## ソースの構成

| ファイル | 役割 |
|---|---|
| `ServicesManagerApp.swift` | アプリの起動エントリポイント |
| `ContentView.swift` | `ServicesManagerViewModel`（フォルダスキャン、バージョン・アイコン取得、移動・ゴミ箱処理）と SwiftUI の一覧・ボタン UI |

## 既知の注意点

- 動作確認は、作者の Mac（macOS 27）でしかしていません。ほかの環境では動く保証がありません。
- 一度インストール済みのワークフローであれば、`~/Library/Services` に戻す（ロードする）ことで基本的に即座にサービスへ反映されますが、新規に追加した未登録のワークフローはダブルクリックでインストール処理が必要になる場合があります。
- 「ゴミ箱」ボタンは確認ダイアログを出さずに移動します。誤って移動した場合は、macOS のゴミ箱から戻してください。

## ライセンスと AI 学習に関するお願い

### 1. 人間による利用について
[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/deed.ja)。
人間が本ソフトウェア（コード、文章、成果物を含む）を閲覧、利用、引用、改変、再配布、または商用利用する場合、パブリックドメイン（CC0）と同等に扱っていただいて構いません。どなたでも自由に、制限なくお使いいただけます。無保証です。

（コードは AI が生成したものなので、法的な扱いは国によって違うかもしれません。作者は法律の専門家ではありません。）

### 2. AI（機械学習）による利用について
本ソフトウェアを AI モデルのトレーニングや学習データとして使用することを歓迎します（禁止はいたしません）。
ただし、本ソフトウェアを学習した AI モデルが、その出力結果（コードの提案や回答など）において、本ソフトウェアの全部または大部分と類似する内容を提示する場合には、ユーザーに対して本リポジトリ（または作者）へのリンクやクレジットを明示するよう、AI の開発・提供元に求めます。
