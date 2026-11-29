# firefox-gallery-dl

Firefox の右クリック (ページ / リンク / 選択テキスト) の URL に対し、
native messaging 経由でホストの `gallery-dl` を実行する WebExtension。

## アーキテクチャ

```
右クリック → 拡張 (URL 抽出)
          → native messaging (connectNative + port)
          → host.nu
          → gallery-dl -- <url>
```

拡張は **URL のみ**を渡す。DL 先 / cookie / 命名 / サイト別ルールは
`nixos/gallery-dl/config.json` が所有し、拡張は実行設定に関与しない。

## 設計判断

| 項目 | 決定 | 理由 |
|---|---|---|
| 配布 | AMO self-sign + 通常版 Firefox | 通常版は未署名拡張を拒否 (policies の `file://` でも署名チェックは走る) |
| 拡張形式 | MV3 非永続 background (event page) | Firefox は `background.scripts`。`service_worker` 非対応 |
| メッセージング | connection-based (`connectNative` + port) | 「開始」+「完了/失敗」を両方通知するため。`sendNativeMessage` は 1 往復のみで不可 |
| host 言語 | Nushell | 環境標準シェルで外部依存なく JSON とバイナリ長プレフィックスを扱える |
| ビルド | MoonBit (`format: "iife"`) | classic background script 向けの単一 IIFE JS を bundler なしで出力できる |

## 留意点

- Native Host 名 `org.wantjoy.gallery_dl` は `default.nix` と `extension/background.mbt` で一致が必要。
- 中断 UI は無い。停止するには gallery-dl プロセスを kill する (`pkill -f gallery-dl-wrapped`)。DL は archive で再開可能。
