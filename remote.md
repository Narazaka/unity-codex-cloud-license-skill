# サインイン用リンクを手元のブラウザーで開く

[SKILL.md](SKILL.md) の手順2で使う標準の認証方法。クラウドデスクトップの有無を問わず、Editorと同じ環境で `License active? no` を確認してから使う。準備と判定が済んでいれば、下の手順2へ進む。

本人が手元のブラウザーからUnity IDでサインインし、アクセスを許可すると、承認の結果がUnityのサーバー経由でCLIに届く。クラウド側のブラウザーも、戻り接続も要らない。サービスアカウントではライセンスを有効化できない。

## 1　通信先と準備

通信先が制限されている環境では、先に許可を得る。次の構成で成功した。個々のホストが省けるかは確かめていない。

| 用途 | ホスト |
|---|---|
| Unity CLIとライセンス部品 | `public-cdn.cloud.unity3d.com` `public-stevedore.unity3d.com` |
| サインイン | `services.api.unity.com` `api.unity.com` |
| 有効化 | `license.unity3d.com` `core.cloud.unity3d.com` `activation.unity3d.com` |
| Unityのパッケージ | `packages.unity.com` `download.packages.unity.com` `cdn.packages.unity.com` |

`cdp.cloud.unity3d.com` などの解析用ホストは遮断したままでも動く。

`prepare.sh` はDebian 13用で、CLIの取得時に `hub-dist.unity3d.com` へ転送される。Ubuntu 24.04では次のように同じ配置を作る。CLIのハッシュは[Homebrewの登録情報](https://github.com/Homebrew/homebrew-cask/blob/HEAD/Casks/u/unity-cli.rb)のLinux x64と照合する。

```bash
S="$PWD/.agents/skills/unity-cloud-license/scripts"
R="$(mktemp -d)/unity-session"
mkdir -p -m 700 "$R/cli/usr/bin" "$R/store/usr/bin" "$R/store/usr/lib/x86_64-linux-gnu"
curl -fsSL --proto '=https' -o "$R/cli/usr/bin/unity" \
  https://public-cdn.cloud.unity3d.com/hub/prod/cli/1.4.0/unity-linux-x64
echo "1999af4083c9b226e5d7d55e3c11e4532f4878271516ce033fdf876c04247d91  $R/cli/usr/bin/unity" | sha256sum --check -
chmod 700 "$R/cli/usr/bin/unity"
apt-get install -y gnome-keyring libsecret-1-0
ln -s "$(command -v gnome-keyring-daemon)" "$R/store/usr/bin/"
bash "$S/session.sh" "$R" check
```

`License active? yes` なら[SKILL.md](SKILL.md)の手順3へ進む。判定できない場合は作業先の権限やSecret Serviceを調べる。`License active? no` の場合のみ次へ進む。

## 2　本人の了解を得る

まず `command -v script` で `script` コマンドが使えることを確認する。CLIは一時的な暗号化鍵束を使う。サインイン中はこのセッションのCLIから本人のアカウントを操作できること、行うのは状態確認、必要な場合のPersonalの有効化、今回のCLIからのサインアウトに限ることを伝える。

**認証セッションごとに、次の2点の明示的な了解を別々に得る。** 過去の了解は引き継がない。リンク表示の許可だけで規約への同意を推定しない。

1. **リンクの表示**　今回のサインイン用リンクがチャットの履歴に残ることを伝え、このチャットに1回だけ表示してよいか確認する。パスワードや確認コードはUnityのページにだけ入力し、チャットには書かないよう伝える。
2. **Personalの有効化**　[Personalの対象条件](https://unity.com/products/unity-personal)、[利用規約](https://unity.com/ja/legal/terms-of-service)、[Editor規約](https://unity.com/ja/legal/editor-terms-of-service/software)を示す。本人が対象者で、両規約を読んで同意し、必要な場合にエージェントが `unity license activate --personal --accept-eula` を実行することを希望するか確認する。

## 3　サインインと有効化

手順2の両方に**本人が明示的に同意した後にだけ**次を実行する。`STATE` は今回の認証専用の新しいディレクトリ。`agreed` は本人の同意をスクリプトに伝えるための印。認証プロセスを終了まで維持できるシェルで実行し、表示された `STATE` のパスを同じ環境の別シェルで使う。

```bash
(
set -euo pipefail
umask 077
STATE="$(mktemp -d)"
printf 'State directory %s\n' "$STATE"
touch "$STATE/agreed"
bash "$S/session.sh" "$R" remote "$STATE" >"$STATE/log" 2>&1
)
```

1. 別シェルで `grep -Fx 'Link ready.' "$STATE/log"` を確認する。`$STATE/link` のUnity公式HTTPSリンクだけをこのチャットで本人に1回だけ表示する。リンクを他のログ、要約、Gitに転記しない。エージェント側では開かない。
2. 本人に手元のブラウザーでリンクを開いてもらう。「Login Completed」と表示されても「Allow Login Request」が残っていれば、権限を確認し、許可する場合だけ押してもらう。証明書の警告が出たら認証を中止する。
3. `grep -Fx 'License active.' "$STATE/log"` で有効化を確認し、同じ環境で `bash "$S/session.sh" "$R" check` を実行する。`License active? yes` なら別の一時鍵束でもライセンスを確認できている。`Signed in.` だけでは有効化の判定にならない。

### 終了と中断

確認後は `touch "$STATE/finish"` でサインアウトする。サインインを待っている間に取り消すときも同じ。プロセスを直接止めない。スクリプトは有効化後およそ10分で自動的にサインアウトする。終了時は `grep -Fx 'Signed out.' "$STATE/log"` とプロセスの終了を確認してから、今回の `$STATE` を片付ける。サインアウトが確認できない場合はその旨を伝える。

`Login did not finish.` などで失敗した場合は、終了を確認し、ライセンスの再判定からやり直す。新しいリンクが必要なら手順2で改めて了解を得る。古いリンクや `agreed` は再利用しない。

有効化したライセンスは `HOME` の下に保存される。[SKILL.md](SKILL.md)の手順3へ戻り、同じユーザー、同じ `HOME` でEditorを起動する。

## 4　画面ありで検証する

インスペクターの描画やPrefab Modeはバッチモードでは確かめられない。`Xvfb` の仮想ディスプレイで `-batchmode` を付けずに起動する。

- rootで起動すると確認のダイアログで止まる。画面を撮って確かめ、`xdotool` などで `Continue anyway` を押す。
- 初回起動ではパッケージの追加処理でスクリプトが再読み込みされ、実行中の検査の状態が消えることがある。先にバッチモードでインポートを済ませ、同じプロジェクトをもう一度起動してから検査する。
- Unityがアクティブでない間は `EditorApplication.hierarchyChanged` などが届かない。ウィンドウマネージャーの無い仮想ディスプレイでは、検査用のウィンドウを閉じるとこの状態になる。閉じた後に `SceneView` などへフォーカスを戻す。

## 確認した構成

Claude Codeのクラウドセッション（Ubuntu 24.04、amd64、root）、Unity CLI 1.4.0、Unity 2022.3.22f1、Unity Personal。Editorの起動、パッケージの取得、VRChat SDKを含むプロジェクトのコンパイル、Editorメソッドの実行まで確認した。
