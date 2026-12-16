#!/usr/bin/env bats

setup() {
  cli="$BATS_TEST_DIRNAME/../gh-project"
  export GH_CALL="$BATS_TEST_TMPDIR/gh-call"
  export PATH="$BATS_TEST_TMPDIR:$PATH"
  unset FAIL_CARD
  cat > "$BATS_TEST_TMPDIR/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  'api /repos/example/tools/issues')
    printf 'issue\n' >> "$GH_CALL"
    cat > /dev/null
    case "${*: -1}" in
      '.id') printf '123\n' ;;
      '[.id, .html_url] | @tsv')
        printf '123\thttps://github.com/example/tools/issues/45\n' ;;
      *) exit 99 ;;
    esac
    ;;
  'api --preview')
    [[ "$4" == /projects/columns/7/cards && "$6" == content_id=123 ]] || exit 99
    printf 'card\n' >> "$GH_CALL"
    if [[ "${FAIL_CARD:-}" == 1 ]]; then
      echo 'card creation failed' >&2
      exit 17
    fi
    if [[ "${*: -1}" == '.content_url' ]]; then
      printf 'https://api.github.com/repos/example/tools/issues/45\n'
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

@test "create-card help documents the browser flag" {
  run bash "$cli" create-card --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"--web"* ]]
  [ ! -e "$GH_CALL" ]
}
