# Unity Cloud License for Codex

クラウドのLinuxデスクトップでUnity Personalを使い、Unity Editorの起動とプロジェクトの読み込みを確認するためのCodexスキルです。Unity Hubの `unityhub://` リンクが開けない環境でも、Unity公式CLIのHTTPS認証を利用できます。端末もデスクトップも操作できないClaude Codeのクラウドセッションなどでは、手元のブラウザーで承認する[別の手順](remote.md)を使います。

**最初に、Editorを実行するデスクトップでライセンスの有効性を確認します。** 有効であればそのまま検証を進めます。認証が必要な場合は、Unity IDへのサインイン、アクセス許可、規約の確認と同意を利用者本人が行います。

## プロジェクトへの導入

Unityプロジェクトのルートで実行します。既に同名のスキルがある場合は、先に変更点を確認してください。

```bash
git clone --depth 1 https://github.com/Narazaka/unity-codex-cloud-license-skill.git .agents/skills/unity-cloud-license
```

プロジェクトのGitでスキルを管理する場合は、代わりに [ZIP](https://github.com/Narazaka/unity-codex-cloud-license-skill/archive/refs/heads/main.zip) を展開し、`SKILL.md`、`remote.md`、`trust.md`、`scripts/` をまとめて `.agents/skills/unity-cloud-license/` にコピーします。

## Codexへの依頼例

新しいセッションで次のように依頼します。

> $unity-cloud-license を使って、このプロジェクトをUnity Editorで開き、初回インポートが成功するか確認してください。

スキルが一覧にない場合は、`.agents/skills/unity-cloud-license/SKILL.md` を直接指定してください。プロジェクト固有の検査があれば、実行するEditorメソッドと成功時のログも指定できます。

## 動作環境

| 項目 | 確認に使った構成 |
|---|---|
| OS | Debian 13 amd64、GUIデスクトップ |
| ブラウザー | Chromium（`/usr/bin/chromium`） |
| 認証 | Unity CLI 1.4.0、D-Bus、GNOME Keyring |
| Editor | Unity 2022.3.22f1 |

Unity Editorと必要なビルドモジュールは別途用意してください。準備スクリプトはUnityとDebianの配布元からパッケージを取得し、SHA-256を照合して作業ディレクトリに展開します。

## 認証情報の扱い

- CLIのログインには一時的な暗号化鍵束を使います。検証が終わったら認証用端末でEnterを押し、`Signed out.` を確認します。
- CLIからのログアウト、ブラウザーのログアウト、ライセンスの返却はそれぞれ別の操作です。
- 認証リンクやライセンスファイルをチャットやGitに貼らないでください。手元のブラウザーで承認する手順でだけ、了解を得たうえでサインイン用リンクをチャットに1回出します。証明書の警告が出た場合は認証を止めて接続を確認します。

[準備から後片付けまでの手順](SKILL.md) · [端末を操作できない環境での手順](remote.md) · [証明書の警告が出た場合](trust.md) · [Unity CLI公式ドキュメント](https://docs.unity.com/en-us/unity-cli/use-unity-cli)
