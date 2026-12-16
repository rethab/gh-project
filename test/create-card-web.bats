#!/usr/bin/env bats

# From the repository root: bats test/create-card-web.bats

setup() {
  cli="$BATS_TEST_DIRNAME/../gh-project"
  export GH_CALL="$BATS_TEST_TMPDIR/gh-call"
  export GH_ISSUE_ARGS="$BATS_TEST_TMPDIR/gh-issue-args"
  export PATH="$BATS_TEST_TMPDIR:$PATH"
  unset FAIL_CARD
  cat > "$BATS_TEST_TMPDIR/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  'api /repos/example/tools/issues')
    printf 'issue\n' >> "$GH_CALL"
    printf '%s\n' "$@" > "$GH_ISSUE_ARGS"
    [[ "${*: -1}" == '[.id, .html_url] | @tsv' ]] || exit 99
    printf '123\thttps://github.com/example/tools/issues/45\n'
    ;;
  'api --preview')
    [[ "$4" == /projects/columns/7/cards && "$6" == content_id=123 ]] || exit 99
    printf 'card\n' >> "$GH_CALL"
    if [[ "${FAIL_CARD:-}" == 1 ]]; then
      echo 'card creation failed' >&2
      exit 17
    fi
    ;;
  'issue view')
    [[ "$3" == https://github.com/example/tools/issues/45 && "$4" == --web ]] || exit 99
    printf 'browser\n' >> "$GH_CALL"
    ;;
  *) exit 99 ;;
esac
EOF
  chmod +x "$BATS_TEST_TMPDIR/gh"
  args=(create-card --owner example --column 7 --issue-repository tools --title "Example")
}

@test "create-card prints the issue URL without launching a browser by default" {
  run bash "$cli" "${args[@]}"
  [ "$status" -eq 0 ]
  [ "$output" = "https://github.com/example/tools/issues/45" ]
  [ "$(cat "$GH_CALL")" = $'issue\ncard' ]
}

@test "create-card --web prints the URL and opens it after card creation" {
  run bash "$cli" "${args[@]}" --web
  [ "$status" -eq 0 ]
  [ "$output" = "https://github.com/example/tools/issues/45" ]
  [ "$(cat "$GH_CALL")" = $'issue\ncard\nbrowser' ]
}

@test "create-card --web does not open a browser when card creation fails" {
  export FAIL_CARD=1
  run bash "$cli" "${args[@]}" --web
  [ "$status" -eq 17 ]
  [[ "$output" == *"card creation failed"* ]]
  [ "$(cat "$GH_CALL")" = $'issue\ncard' ]
}

@test "create-card passes title and labels as fields so quotes survive" {
  run bash "$cli" create-card --owner example --column 7 --issue-repository tools \
    --title 'Say "hi" \ bye' --label 'bug,help wanted'
  [ "$status" -eq 0 ]
  grep -Fxq 'title=Say "hi" \ bye' "$GH_ISSUE_ARGS"
  grep -Fxq 'labels[]=bug' "$GH_ISSUE_ARGS"
  grep -Fxq 'labels[]=help wanted' "$GH_ISSUE_ARGS"
  ! grep -q -- '--input' "$GH_ISSUE_ARGS"
}

@test "create-card sends no labels field when none are given" {
  run bash "$cli" "${args[@]}"
  [ "$status" -eq 0 ]
  ! grep -q '^labels' "$GH_ISSUE_ARGS"
}

@test "create-card help documents the browser flag" {
  run bash "$cli" create-card --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"--web"* ]]
  [ ! -e "$GH_CALL" ]
}
