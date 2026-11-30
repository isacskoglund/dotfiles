usage() {
  cat <<EOF
Usage: mkproject <name> [options]
       mkproject --here [options]

Scaffold a devenv-based project: create the directory (unless --here),
optionally create a GitHub repo, and generate a devenv.nix that imports
the language/cloud profiles you choose (see: $PROFILES_DIR).

Modes (choose one):
  (default)   Create ./<name>, git init, and create a GitHub repo (gh repo create)
  --local     Create ./<name> and git init, but skip GitHub entirely
  --here      Don't touch git/GitHub at all; just add devenv files to the
              current directory (for a repo you already cloned, e.g. a new job)

Options:
  --lang LIST   Comma-separated language profiles: rust,go,python,node.
                Omit to pick interactively via fzf.
  --cloud LIST  Comma-separated cloud profiles: gcloud,aws,azure,docker.
                Omit to pick interactively via fzf.
  --public      Make the GitHub repo public (default: private)
  -h, --help    Show this help
EOF
}

mode=new
name=""
lang_list=""
cloud_list=""
visibility=private

while [[ $# -gt 0 ]]; do
  case "$1" in
    --here) mode=here; shift ;;
    --local) mode=local; shift ;;
    --lang) lang_list=$2; shift 2 ;;
    --cloud) cloud_list=$2; shift 2 ;;
    --public) visibility=public; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "mkproject: unknown option: $1" >&2; usage >&2; exit 1 ;;
    *)
      if [[ -n "$name" ]]; then
        echo "mkproject: unexpected argument: $1" >&2; exit 1
      fi
      name=$1; shift ;;
  esac
done

if [[ "$mode" != "here" && -z "$name" ]]; then
  echo "mkproject: project name required (or pass --here)" >&2
  usage >&2
  exit 1
fi

# Prints the chosen profile names (one per line) for a given kind (lang/cloud).
# Uses the comma list if given, otherwise an interactive fzf multi-select
# over the profiles available in $PROFILES_DIR/<kind>.
select_profiles() {
  local kind=$1 list=$2 dir="$PROFILES_DIR/$1"
  if [[ -n "$list" ]]; then
    IFS=',' read -ra items <<< "$list"
    printf '%s\n' "${items[@]}"
    return
  fi
  local available=()
  shopt -s nullglob
  for f in "$dir"/*.nix; do
    available+=("$(basename "$f" .nix)")
  done
  shopt -u nullglob
  [[ ${#available[@]} -eq 0 ]] && return
  printf '%s\n' "${available[@]}" \
    | fzf --multi --prompt "${kind}> " --header "tab=select, enter=confirm, esc=none" \
    || true
}

mapfile -t langs < <(select_profiles lang "$lang_list")
mapfile -t clouds < <(select_profiles cloud "$cloud_list")

# Drop blanks (e.g. fzf producing nothing when nothing selected/esc pressed).
filtered_langs=()
for l in "${langs[@]}"; do [[ -n "$l" ]] && filtered_langs+=("$l"); done
filtered_clouds=()
for c in "${clouds[@]}"; do [[ -n "$c" ]] && filtered_clouds+=("$c"); done
langs=("${filtered_langs[@]}")
clouds=("${filtered_clouds[@]}")

for l in "${langs[@]}"; do
  if [[ ! -f "$PROFILES_DIR/lang/$l.nix" ]]; then
    echo "mkproject: unknown language profile '$l'" >&2
    exit 1
  fi
done
for c in "${clouds[@]}"; do
  if [[ ! -f "$PROFILES_DIR/cloud/$c.nix" ]]; then
    echo "mkproject: unknown cloud profile '$c'" >&2
    exit 1
  fi
done

if [[ "$mode" == "here" ]]; then
  target_dir=$PWD
else
  target_dir="$PWD/$name"
  mkdir -p "$target_dir"
fi
cd "$target_dir"

echo "==> Scaffolding devenv in $target_dir"
devenv init >/dev/null

mkdir -p profiles/lang profiles/cloud
imports=()
for l in "${langs[@]}"; do
  cp "$PROFILES_DIR/lang/$l.nix" "profiles/lang/$l.nix"
  imports+=("./profiles/lang/$l.nix")
done
for c in "${clouds[@]}"; do
  cp "$PROFILES_DIR/cloud/$c.nix" "profiles/cloud/$c.nix"
  imports+=("./profiles/cloud/$c.nix")
done
rmdir profiles/lang profiles/cloud 2>/dev/null || true

{
  echo "{ pkgs, lib, config, inputs, ... }:"
  echo ""
  echo "{"
  if [[ ${#imports[@]} -gt 0 ]]; then
    echo "  imports = ["
    for i in "${imports[@]}"; do
      echo "    $i"
    done
    echo "  ];"
  fi
  echo "}"
} > devenv.nix

devenv allow >/dev/null 2>&1 || true

if [[ "$mode" != "here" ]]; then
  if [[ ! -d .git ]]; then
    git init -q
  fi
  git add -A
  git commit -q -m "Initial project scaffold via mkproject"
fi

if [[ "$mode" == "new" ]]; then
  echo "==> Creating GitHub repo ($visibility)"
  gh repo create "$name" "--$visibility" --source=. --remote=origin --push
fi

echo "==> Done. cd $target_dir && devenv shell"
if [[ ${#langs[@]} -eq 0 && ${#clouds[@]} -eq 0 ]]; then
  echo "    (no profiles selected — edit devenv.nix / profiles/ to add some)"
fi
