# Resolve the native runtime from the same revision as the Blood bindings.
mlx_rev=$(awk '$1 == "name:" { mlx = ($2 == "\"mlx\"") }
    mlx && $1 == "commit:" { gsub(/"/, "", $2); print $2; exit }' speech/package.lock)
if ! printf '%s\n' "$mlx_rev" | grep -Eq '^[0-9a-f]{40}$'; then
    echo "Missing locked mlx revision. Run blood pkg lock in speech." >&2
    exit 1
fi
mlx_dir="$PWD/speech/.native/$mlx_rev"
