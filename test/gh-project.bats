#!/usr/bin/env bats

# From the repository root: bats test/gh-project.bats

setup() {
  cli="$BATS_TEST_DIRNAME/../gh-project"
  export GH_CALL="$BATS_TEST_TMPDIR/gh-call"
  export PATH="$BATS_TEST_TMPDIR:$PATH"
  unset user org owner repository project_id column_id
  cat > "$BATS_TEST_TMPDIR/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >> "$GH_CALL"
EOF
  chmod +x "$BATS_TEST_TMPDIR/gh"
}

@test "list defaults to the current repository" {
  run bash "$cli" list
  [ "$status" -eq 0 ]
  grep -Fxq '/repos/{owner}/{repo}/projects' "$GH_CALL"
}

@test "list accepts an explicit owner and repository" {
  run bash "$cli" list --owner example --repository tools
  [ "$status" -eq 0 ]
  grep -Fxq '/repos/example/tools/projects' "$GH_CALL"
}

@test "list rejects combining a user and organization before calling gh" {
  run bash "$cli" list --user example --org tools
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid flags in combination with user"* ]]
  [ ! -e "$GH_CALL" ]
}

@test "list-columns requires a project before calling gh" {
  run bash "$cli" list-columns
  [ "$status" -eq 1 ]
  [[ "$output" == *"Missing project"* ]]
  [ ! -e "$GH_CALL" ]
}

@test "list-columns forwards the project ID" {
  run bash "$cli" list-columns --project 42
  [ "$status" -eq 0 ]
  grep -Fxq 'projects/42/columns' "$GH_CALL"
}

@test "list-cards forwards the column ID" {
  run bash "$cli" list-cards --column 17
  [ "$status" -eq 0 ]
  grep -Fxq '/projects/columns/17/cards' "$GH_CALL"
}

@test "list-cards help does not call gh" {
  run bash "$cli" list-cards --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"gh project list-cards"* ]]
  [ ! -e "$GH_CALL" ]
}
