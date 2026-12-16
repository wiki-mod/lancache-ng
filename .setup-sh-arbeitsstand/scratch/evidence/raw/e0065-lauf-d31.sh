set -euo pipefail
print_step() { printf "\n${BOLD}${CYAN}▶ %s${RESET}\n" "$*"; }
print_ok()   { printf "  ${GREEN}✓${RESET} %s\n" "$*"; }
print_warn() { printf "  ${YELLOW}⚠${RESET} %s\n" "$*"; }
print_error(){ printf "  ${RED}✗${RESET} %s\n" "$*" >&2; }
print_skip() { printf "  ${YELLOW}↷${RESET} SKIP: %s\n" "$*" >&2; }
die()        { print_error "$*"; exit 1; }
list_has() {
    local needle="$1" item
    local -a items=("${@:2}")
    if (( ${#items[@]} == 1 )) && [[ "${items[0]}" == *$'\n'* ]]; then
        mapfile -t items <<< "${items[0]}"
    fi
    for item in "${items[@]}"; do
        [[ -z "$item" || "$item" != "$needle" ]] || return 0
    done
    return 1
}
lines_joined() {
    local sep="$1" out="" line first=1
    while IFS= read -r line; do
        if (( first )); then
            out="$line" first=0
        else
            out+="${sep}${line}"
        fi
    done <<< "$2"
    printf '%s\n' "$out"
}
lancache_sot_read() {
    local kind="$1" key="$2" block="$3" sot="$LANCACHE_SOT" text="$LANCACHE_SOT_TEXT" value
    value=$(awk -v b="${block}:" -v k="  ${key}:" -v kind="$kind" '
        function unq(s) { sub(/^"/, "", s); sub(/"$/, "", s); return s }
        $0 == b { f = 1; next }
        f && /^[^ #]/ { exit }
        f && !l && kind == "value" && index($0, k) == 1 {
            v = substr($0, length(k) + 1); sub(/^ +/, "", v); print unq(v); exit
        }
        f && !l && kind == "list" && $0 == k { l = 1; next }
        l && /^    - / { print unq(substr($0, 7)); next }
        l && /^    #/ { next }
        l { exit }' <<< "$text") \
        || die "Failed to read ${block}.${key} from ${sot}."
    [[ -n "$value" ]] || die "${sot} defines no ${block}.${key} ${kind}."
    printf '%s\n' "$value"
}
lancache_sot_value() {
    lancache_sot_read value "$1" "$2"
}
lancache_release_rows() {
    local kind="$1" sot="$LANCACHE_SOT" text="$LANCACHE_SOT_TEXT" rows counts n_channel n_release
    rows=$(awk '
        /^[^ #]/ { top = $0; sub(/:.*/, "", top); next }
        top != "release" || /^ *#/ || /^ *$/ { next }
        { depth = match($0, /[^ ]/) - 1; line = substr($0, depth + 1)
          key = line; sub(/:.*/, "", key); val = line; sub(/^[^:]*: */, "", val) }
        depth == 2 { sec = key; next }
        depth == 4 && sec == "channels" { ch = key; print "channel", ch; next }
        depth == 4 && sec == "retired_channels" { gsub(/^"|"$/, "", val); print "retired", key, val; next }
        depth == 6 && sec == "channels" && key == "release_tags" && val == "true" { print "release", ch; next }
        depth == 6 && sec == "channels" && key == "ref" { print "ref", ch, val; next }
        depth == 6 && sec == "channels" && key == "source_ref" { print "source", ch, val; next }
        depth == 6 && sec == "channels" && key == "former_names" {
            gsub(/^\[|\] *$/, "", val); n = split(val, list, / *, */)
            for (i = 1; i <= n; i++) if (list[i] != "") print "former", list[i], ch
        }' <<< "$text") || die "Failed to read the release block of ${sot}."
    counts=$(awk '$1 == "channel" { c++ } $1 == "release" { r++ }
        END { print c + 0, r + 0 }' <<< "$rows") || die "Failed to count the release rows of ${sot}."
    read -r n_channel n_release <<< "$counts"
    [[ "$n_channel" -ge 1 && "$n_release" -eq 1 ]] \
        || die "${sot} needs release channels and one release_tags channel."
    awk -v k="$kind" '$1 == k { sub(/^[^ ]+ /, ""); print }' <<< "$rows"
}
lancache_channel_words() {
    local channels formers
    channels=$(lancache_release_rows channel) || exit $?
    formers=$(lancache_release_rows former) || exit $?
    printf '%s\n' "$channels"
    awk '{ print $1 }' <<< "$formers"
}
lancache_stack_pointer_channel_for() {
    local channel="$1" formers target
    formers=$(lancache_release_rows former) || exit $?
    target=$(awk -v a="$channel" '$1 == a { print $2; exit }' <<< "$formers")
    printf '%s\n' "${target:-$channel}"
}
lancache_tag_kind() {
    local tag="$1" words
    [[ -n "$tag" ]] || return 0
    words=$(lancache_channel_words) || exit $?
    if list_has "$tag" "$words"; then
        printf 'channel\n'
    elif [[ "$tag" == sha-* || "$tag" == v[0-9]* ]]; then
        printf 'fixed\n'
    fi
}
lancache_channel_of() {
    local channel="$1" tag="$2" kind
    if [[ -z "$channel" ]]; then
        kind=$(lancache_tag_kind "$tag") || exit $?
        [[ "$kind" != channel ]] || channel="$tag"
    fi
    printf '%s\n' "$channel"
}
validate_lancache_image_channel() {
    local channel="$1" accepted reason valid
    accepted=$(lancache_channel_words) || exit $?
    [[ -z "$channel" ]] || ! list_has "$channel" "$accepted" || return 0
    valid=$(lancache_release_rows channel) || exit $?
    valid=$(lines_joined ' ' "$valid")
    reason=$(retired_channel_reason "$channel") || exit $?
    [[ -z "$reason" ]] \
        || die "LANCACHE_IMAGE_CHANNEL=$channel is no longer supported ($reason). Set LANCACHE_IMAGE_CHANNEL to one of: $valid; then re-run setup.sh."
    die "LANCACHE_IMAGE_CHANNEL must be one of: $valid."
}
shell_or_env_value() {
    local key="$1" env_file="${2:-}" value="${!1:-}"
    if [[ -z "$value" && -n "$env_file" && -f "$env_file" ]]; then
        value=$(get_env_var "$key" "$env_file") || exit $?
    fi
    printf '%s\n' "$value"
}
is_release_tag() {
    local tag="$1" final pre
    final=$(lancache_sot_value tag_final release) || exit $?
    pre=$(lancache_sot_value tag_prerelease release) || exit $?
    [[ "$tag" =~ $final || "$tag" =~ $pre ]]
}
is_commit_image_tag() {
    local tag="$1" commit
    commit=$(lancache_sot_value tag_commit release) || exit $?
    [[ "$tag" =~ $commit ]]
}
validate_lancache_image_tag() {
    local tag="$1"

    case "$tag" in
        sha-*)
            # What: short or malformed sha- pin stops
            # Why: AG-REL-015: full 40-hex SHA only
            # From: Issue #1683 | PR #1912
            is_commit_image_tag "$tag" \
                || die "LANCACHE_IMAGE_TAG '$tag' is not sha-<40-hex commit SHA>. Set the full commit SHA, a vX.Y.Z tag or a channel."
            return 0
            ;;
    esac

    is_release_tag "$tag" \
        || die "LANCACHE_IMAGE_TAG must be sha-<40-hex commit SHA> or a vX.Y.Z / vX.Y.Z-rc.N release tag."
}
lancache_direct_image_tag() {
    local tag="$1" kind
    kind=$(lancache_tag_kind "$tag") || exit $?
    case "$kind" in
        channel) lancache_stack_pointer_channel_for "$tag" ;;
        fixed)
            validate_lancache_image_tag "$tag"
            printf '%s\n' "$tag"
            ;;
        *) return 1 ;;
    esac
}
resolve_lancache_image_channel() {
    local env_file="${1:-}" channel tag release

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "$env_file") || exit $?
    tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
    channel=$(lancache_channel_of "$channel" "$tag") || exit $?

    release=$(lancache_release_rows release) || exit $?
    channel="${channel:-$release}"
    validate_lancache_image_channel "$channel"
    lancache_stack_pointer_channel_for "$channel"
}
resolve_lancache_image_tag() {
    local env_file="${1:-}" tag="${LANCACHE_IMAGE_TAG:-}" channel="" words kind

    words=$(lancache_channel_words) || exit $?
    lancache_direct_image_tag "$tag" && return 0

    # What: a stored fixed tag wins over the channel word
    # Why: the fixed tag is the one sign of a fixed install
    # From: Issue #1683 | PR #2020
    if [[ -z "$tag" ]]; then
        tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
        kind=$(lancache_tag_kind "$tag") || exit $?
        if [[ "$kind" = fixed ]]; then
            lancache_direct_image_tag "$tag"
            return 0
        fi
    fi

    channel=$(shell_or_env_value LANCACHE_IMAGE_CHANNEL "$env_file") || exit $?

    if [[ -n "$channel" ]] && list_has "$channel" "$words"; then
        lancache_stack_pointer_channel_for "$channel"
        return 0
    elif [[ -n "$channel" ]]; then
        validate_lancache_image_channel "$channel"
    fi

    [[ -n "$tag" ]] || tag=$(shell_or_env_value LANCACHE_IMAGE_TAG "$env_file") || exit $?
    lancache_direct_image_tag "$tag" && return 0

    [[ -n "$tag" ]] || tag=$(lancache_release_archive_tag_or_empty) || exit $?
    if [[ -z "$tag" ]]; then
        channel=$(resolve_lancache_image_channel "$env_file") || exit $?
        lancache_stack_pointer_channel_for "$channel"
        return 0
    fi

    validate_lancache_image_tag "$tag"
    printf '%s\n' "$tag"
}
LANCACHE_SOT=.github/yaml/build-manifest.yml
LANCACHE_SOT_TEXT=$(cat /opt/lancache_ng/tmp/sot.yml)
printf 'channel words: %s\n' "$(lancache_channel_words | paste -sd ' ')"
printf 'release row:   %s\n' "$(lancache_release_rows release)"
for pair in "latest nightly" "nightly latest" "latest v1.2.3" "nightly sha-0123456789abcdef0123456789abcdef01234567"; do
  read -r ch tg <<< "$pair"
  c=$(LANCACHE_IMAGE_CHANNEL=$ch LANCACHE_IMAGE_TAG=$tg resolve_lancache_image_channel "")
  t=$(LANCACHE_IMAGE_CHANNEL=$ch LANCACHE_IMAGE_TAG=$tg resolve_lancache_image_tag "")
  printf 'CHANNEL=%-8s TAG=%-50s -> channel=%-10s tag=%s\n' "$ch" "$tg" "$c" "$t"
done
