---
name: unity-cloud-license
description: Use when Unity Editor or Unity Personal needs activation on a managed Linux cloud desktop, unityhub:// is blocked, the CLI has no Secret Service, the person cannot operate the cloud terminal or browser, or a different shell reports No licenses. Unity ライセンス認証、クラウドでの Editor 検証。
---

# クラウドでUnity Personalを使って検証する

**Editorを動かすデスクトップの端末で、最初に有効性を確認する。** 同じファイルが見えていても、別の実行環境のライセンス、鍵束、作業用メモリーが共有されるとは限らない。有効ならログインを省き、検証へ進む。手順だけを持ち運び、認証状態は移さない。

**本人にお願いする操作** はUnity IDへのサインイン、アクセス許可、必要な場合の規約同意。認証が必要なときだけ操作を渡す。

## 1　準備と判定

Debian 13 amd64、Chromium、Unity CLI 1.4.0、Editor 2022.3.22f1で試した構成。Editorと必要なビルドモジュールは別途用意する。バージョンは対象の `ProjectSettings/ProjectVersion.txt` で確認する。既存のHubや鍵束で使用中のアカウントは変更しない。

対象のUnityプロジェクトのルートで実行する。以下では、このスキルを `.agents/skills/unity-cloud-license/` に配置したと仮定する。他の場所にインストールしたときは `S` をこのファイルと同じフォルダーの `scripts` の絶対パスに変更する。作業先 `R` はプロジェクト外で、デスクトップの端末から書き込める新しいディレクトリを指定する。準備には Bash、Python 3、curl、dpkg、D-Bus、gdbus、libsecret が必要。スクリプトは公式の配布物を固定のSHA-256と照合して展開する。取得や照合に失敗したら、配布元とバージョンを確認する。

```bash
S="$PWD/.agents/skills/unity-cloud-license/scripts"
R="$(mktemp -d)/unity-session"
printf 'Work directory %s\n' "$R"
bash "$S/prepare.sh" "$R" && bash "$S/session.sh" "$R" check
```

- `License active? yes` なら手順3へ。既存の認証をログアウトしない。
- `no` のときは、デスクトップの端末であることを確認してから手順2へ。本人がクラウド側の端末を操作できない環境（Claude Codeのクラウドなど）では、手順2の代わりに[別の端末で承認する手順](remote.md)を使う。ここでの `Signed in to private store?` は新しい一時鍵束の状態だけを示す。
- 準備済みのディレクトリで再確認するには `bash "$S/session.sh" "$R" check` だけを使う。判定不能なら停止。作業先とCLIの設定先が書き込み可能か、Secret Serviceが起動したかを調べる。通常シェルの `No licenses` だけを根拠に再認証しない。

## 2　本人に操作を渡す

1. 使用するChromiumの同じプロファイルで[公開の規約ページ](https://unity.com/ja/legal/terms-of-service)を開き、サイト情報で「Connection is secure」を確認する。警告が出たら下の表を参照。
2. 使い捨ての暗号化鍵束でのサインインについて本人の了解を得る。公開ページを同じChromiumで開いたまま、デスクトップの端末で `bash "$S/session.sh" "$R" login` を起動。Enterの前に操作を本人へ渡す。本人が入力中は画面を取得しない。
3. **本人の操作**　Enterでブラウザーを開き、Unity IDでログイン。ページ名が「Login Completed」でも「Allow Login Request」が残っていれば権限を確認し、許可する場合だけ押す。端末に戻って `Signed in.` の後を確認する。
4. **本人の操作**　有効化の案内が出た場合のみ、[Personalの対象条件](https://unity.com/products/unity-personal)、[利用規約](https://unity.com/ja/legal/terms-of-service)、[Editor規約](https://unity.com/ja/legal/editor-terms-of-service/software)を読む。対象者で同意する場合だけ本人が端末に `AGREE` と入力する。自動入力や代理入力は禁止。別の回答で中止できる。
5. `License active.` の表示後は端末を開いたまま操作を返してもらう。ブラウザーに一時追加した証明書があればこの時点で取り除き、追加前の状態に戻ったことを確認する。エラーや中断時も同様。

## 3　Editorを検証する

同じデスクトップの別端末で実行する。手順1の作業先を `R`、Unity実行ファイルの絶対パスを `EDITOR_PATH`、検証用のプロジェクトコピーの絶対パスを `PROJECT_COPY` に設定する。対象のパッケージを復元し、空き容量を確認する。信頼できるプロジェクトだけを開く。インポート時にもEditorスクリプトが実行される。

既定では初回インポートを確認する。追加の検査がある場合は `UNITY_CHECK_METHOD` にプロジェクトに実在する静的メソッドの完全修飾名、`UNITY_CHECK_PASS` にその検査だけが成功時に出力するログ行を指定する。ビルド対象を指定する場合は `UNITY_BUILD_TARGET` に `Win64` などの値を設定し、対応するモジュールを用意する。

```bash
(
set -euo pipefail
umask 077
: "${R:?手順1の作業先を指定}"
: "${EDITOR_PATH:?Unity実行ファイルの絶対パスを指定}"
: "${PROJECT_COPY:?検証用コピーの絶対パスを指定}"
test -x "$EDITOR_PATH"
test -f "$PROJECT_COPY/ProjectSettings/ProjectVersion.txt"
U="$R/cli/usr/bin/unity"
LOG=$(mktemp -d "$R/test.XXXXXXXX")
printf 'Log directory %s\n' "$LOG"
export NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt
args=(-nographics -job-worker-count 3)
if [[ -n ${UNITY_BUILD_TARGET:-} ]]; then
  args+=(-buildTarget "$UNITY_BUILD_TARGET")
fi
run_editor() {
  "$U" --non-interactive --no-log-proxy run "$PROJECT_COPY" \
    --editor-path "$EDITOR_PATH" --log-file "$LOG/$1.log" --timeout 2000 --no-tail \
    -- "${args[@]}" "${@:2}" >"$LOG/$1-cli.log" 2>&1
}
run_editor import
grep -Fx 'Exiting batchmode successfully now!' "$LOG/import.log"
if [[ -n ${UNITY_CHECK_METHOD:-} || -n ${UNITY_CHECK_PASS:-} ]]; then
  : "${UNITY_CHECK_METHOD:?検査メソッドを指定}"
  : "${UNITY_CHECK_PASS:?成功時のログ行を指定}"
  run_editor check -executeMethod "$UNITY_CHECK_METHOD"
  grep -Fx -- "$UNITY_CHECK_PASS" "$LOG/check.log"
fi
)
```

CLIの `run` はバッチ起動と終了を管理する。`-quit` を渡すと予約済み引数として拒否される。初回インポートと検査を分け、**終了コード0と今回のログの成功行の両方**を確認する。上の終了行はEditor 2022.3.22f1の例。他のバージョンで異なる場合は、その版の終了ログを調べる。失敗時は表示されたログディレクトリ内のCLIとEditorのログを確認する。インポートだけの場合はその範囲を明記し、描画や実機での動作は別途検証する。

## 4　終了する

Editor終了後、今回の認証用端末だけでEnterを押す。`Signed out.` と端末の終了を確認する。スクリプトはCLIからログアウトし、一時鍵束を破棄する。未確認なら成功と報告しない。ブラウザーのサインイン状態とライセンスの返却は別管理。許可なく既存アカウントをログアウトしたりライセンスを返却したりしない。検証コピー、ログ、展開先とその一時親ディレクトリなど、今回作成した一時物だけを片付ける。

認証リンク、個人情報、CLIの生のJSON、鍵束、証明書、ライセンスファイルをチャット・Git・配布物に残さない。例外は、[別の端末で承認する手順](remote.md)で本人の了解を得て渡すサインイン用リンクだけ。状態は `unity auth status` の `data.loggedIn` と `unity license status` の `data.active` で区別する。

## 症状から切り分ける

| 症状 | 確認と対応 |
|---|---|
| Hubからの `unityhub://` が拒否される | ハンドラー登録済みでも管理ポリシーの URLBlocklist で止まる場合がある。制限は変更せず公式CLIのHTTPS認証を使う。戻りURLをコピー、再生、共有しない。 |
| 本人が操作できる端末やブラウザーがクラウド側に無い | [別の端末で承認する手順](remote.md)を使う。サービスアカウントではライセンスを有効化できない。 |
| `NET::ERR_CERT_AUTHORITY_INVALID` | 警告を無視しない。ブラウザーのプロファイルとOSの信頼ストアの違いを確認。中継環境では[証明書の確認手順](trust.md)を参照。 |
| `Failed to open URI` | 隔離したD-Busで標準のURL起動が失敗しうる。同梱スクリプトはログイン中だけUnity公式のHTTPSリンクを通常のChromiumに渡す。ポリシーで禁止されていれば停止する。 |
| 一時鍵束でログインできない | 平文保存に切り替えない。D-Bus、libsecret、書き込み権限を確認。ブラウザーの許可完了前に端末を閉じない。 |
| 有効なのにCLIが終了コード6 | `run` の引数、Editorログ内の最初の具体的なエラー、最後の例外を確認する。権利取得後に生成処理が動いていれば、認証の再試行を急がない。 |
| 初回だけ `Assets/UdonSharp/UtilityScripts` で `Could not retrieve C# class` | SDKが追加したスクリプトを読み込むため同じコピーを開き直す。再発したら実際のコンパイルエラーを調べる。 |

[Unity公式のアカウント・ライセンス操作](https://docs.unity.com/en-us/unity-cli/reference/accounts-licenses-cloud-commands) ・ [Editorの操作](https://docs.unity.com/en-us/unity-cli/reference/editor-project-commands)
