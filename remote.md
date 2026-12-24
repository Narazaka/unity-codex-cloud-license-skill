# 端末もデスクトップも操作できないクラウドで使う

Claude Codeのクラウドセッションのように、本人がクラウド側の端末やブラウザーを操作できない環境向けの手順。[SKILL.md](SKILL.md) の手順2の代わりに使い、それ以外は同じ手順に従う。

Unity CLIはリモートでの利用を想定しており、表示されたURLをサインインできる別の端末のブラウザーで開けばよい。承認の結果はUnityのサーバー経由でCLIに届く。クラウド側のブラウザーも、戻り接続も要らない。サービスアカウントではライセンスを有効化できないので、本人のサインインは省けない。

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

`License active? yes` ならSKILL.mdの手順3へ進む。サインインを頼む前に、ライセンスなしでEditorを一度起動し、`No valid Unity Editor license found.` だけで止まることを確かめておくと、認証以外の失敗を先に見つけられる。

## 2　本人の了解を得る

次の2つは通常の手順と扱いが違う。**そのセッションごとに**説明し、両方に明示的な了解を得る。過去の了解は引き継がない。

1. **サインイン用リンクをチャットに1回だけ出す。** PKCE方式なので、リンクだけを入手しても本人のトークンは取り出せない。パスワードや確認コードはUnityのページにだけ入力し、チャットには書かないよう伝える。
2. **本人の同意を受けて、エージェントが有効化コマンドを実行する。** 先に[Personalの対象条件](https://unity.com/products/unity-personal)、[利用規約](https://unity.com/ja/legal/terms-of-service)、[Editor規約](https://unity.com/ja/legal/editor-terms-of-service/software)を示し、対象者で同意する場合だけ進めてもらう。

サインイン中は、このセッションのCLIから本人のアカウントを操作できることも伝える。行うのは状態確認とPersonalの有効化だけ。

## 3　サインインと有効化

`STATE` は端末の代わりに使う新しいディレクトリ。`agreed` は、手順2の同意を**本人から受け取った後にだけ**作る。`session.sh` はサインインが終わるまで戻らないので、バックグラウンドで動かす。

```bash
STATE="$(mktemp -d)"
touch "$STATE/agreed"
bash "$S/session.sh" "$R" remote "$STATE" >"$STATE/log" 2>&1 &
until [[ -e $STATE/link ]] || ! kill -0 $! 2>/dev/null; do sleep 1; done
cat "$STATE/link"
```

1. リンクを本人に渡す。「Login Completed」と表示されても「Allow Login Request」が残っていれば、権限を確認して許可してもらう。
2. `$STATE/log` に `License active.` が出るのを待つ。`Login did not finish.` なら、最初からやり直して新しいリンクを出す。
3. 別に `bash "$S/session.sh" "$R" check` を実行する。毎回新しい鍵束を使うので、`License active? yes` ならサインアウト後もライセンスを使える。
4. `touch "$STATE/finish"` でサインアウトする。`$STATE/log` の `Signed out.` を確認してから、`$STATE` を片付ける。サインインを待っている間に取り消すときも同じ。プロセスを直接止めない。

有効化したライセンスは `HOME` の下に保存される。Editorも同じ `HOME` で起動する。

## 4　画面ありで検証する

インスペクターの描画やPrefab Modeはバッチモードでは確かめられない。`Xvfb` の仮想ディスプレイで `-batchmode` を付けずに起動する。

- rootで起動すると確認のダイアログで止まる。画面を撮って確かめ、`xdotool` などで `Continue anyway` を押す。
- 初回起動ではパッケージの追加処理でスクリプトが再読み込みされ、実行中の検査の状態が消えることがある。先にバッチモードでインポートを済ませ、同じプロジェクトをもう一度起動してから検査する。
- Unityがアクティブでない間は `EditorApplication.hierarchyChanged` などが届かない。ウィンドウマネージャーの無い仮想ディスプレイでは、検査用のウィンドウを閉じるとこの状態になる。閉じた後に `SceneView` などへフォーカスを戻す。

## 確認した構成

Claude Codeのクラウドセッション（Ubuntu 24.04、amd64、root）、Unity CLI 1.4.0、Unity 2022.3.22f1、Unity Personal。Editorの起動、パッケージの取得、VRChat SDKを含むプロジェクトのコンパイル、Editorメソッドの実行まで確認した。
