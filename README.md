# Unity Cloud License for Codex

クラウドのLinux環境でUnity Personalを使い、Unity Editorの起動とプロジェクトの読み込みを確認するためのCodexスキルです。

**まず、Editorを実行する環境でライセンスを確認します。** 有効な場合はそのまま検証に進みます。認証が必要な場合は、クラウドデスクトップが使える環境でも、[チャットに表示したリンクを手元のブラウザーで開く方法](remote.md)を標準とします。Unity公式CLIが承認結果を受け取るので、クラウド側でブラウザーや `unityhub://` リンクを開く必要はありません。

リンクの共有を避けたい場合などは、[クラウドデスクトップで直接サインインする方法](SKILL.md#クラウドデスクトップを使う場合)も選べます。どちらの場合も、Unity IDへのサインイン、アクセス許可、規約の確認と同意は利用者本人が行います。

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
| OS | Debian 13 amd64、[Ubuntu 24.04 amd64](remote.md) |
| ブラウザー | 標準は手元のブラウザー。クラウドデスクトップでの認証にはChromium（`/usr/bin/chromium`）を使用 |
| 認証 | Unity CLI 1.4.0、D-Bus、GNOME Keyring、リンク表示には `script` コマンド |
| Editor | Unity 2022.3.22f1 |

Unity Editorと必要なビルドモジュールは別途用意してください。Debian用の準備スクリプトはUnityとDebianの配布元からパッケージを取得し、SHA-256を照合して作業ディレクトリに展開します。

## 認証情報の扱い

- リンク方式では毎回、サインイン用リンクをこのチャットに1回だけ表示する許可と、本人が対象条件・規約を確認してPersonalの有効化を依頼する意思を、別々に確認します。
- パスワードや確認コードはUnityのページにだけ入力してください。リンクの転送や再掲は避けてください。証明書の警告が出た場合は認証を止めて接続を確認します。
- 一時的な暗号化鍵束を使い、認証セッションの終了時にCLIの `Signed out.` を確認します。ブラウザーのログアウトとライセンスの返却は別の操作です。

[準備から後片付けまでの手順](SKILL.md) · [手元のブラウザーで承認する手順](remote.md) · [クラウドデスクトップで証明書の警告が出た場合](trust.md) · [Unity CLI公式ドキュメント](https://docs.unity.com/en-us/unity-cli/use-unity-cli)
