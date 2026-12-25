#!/bin/sh
# Install the Thoth agent skills for Claude Code, Codex and any agent that reads
# Agent Skills, from a released version of github.com/atensecurity/thoth-skills.
#
# Recommended: download this script from a release, check it, then run it.
#
#   curl -fsSLO https://github.com/atensecurity/thoth-skills/releases/download/vX.Y.Z/install.sh
#   curl -fsSLO https://github.com/atensecurity/thoth-skills/releases/download/vX.Y.Z/checksums.txt
#   grep ' install.sh$' checksums.txt | shasum -a 256 -c -     # or: sha256sum -c -
#   sh install.sh --ref vX.Y.Z
#
# Convenient: one line. You run whatever the URL serves at that moment.
#
#   curl -fsSL https://raw.githubusercontent.com/atensecurity/thoth-skills/main/install.sh | sh
#
# Run `sh install.sh --help` for the options, and see README.md ("Install") for
# what is checked and what is not.
#
# What this script does and never does:
#   - it downloads a release archive and its checksums.txt over HTTPS, and
#     writes nothing unless the archive's SHA-256 is the one listed;
#   - it copies thoth-* skill folders only, records each one in
#     .thoth-skills-installed in the same directory, and removes only what
#     that file records;
#   - it never runs anything it downloaded, never asks for sudo, and never
#     reads, asks for or prints a key, token or password;
#   - it never downloads an enterprise kit: --kit takes a file or folder you
#     already have, and checks it before copying anything from it.
set -eu

REPO="atensecurity/thoth-skills"
PLUGIN="thoth@atensecurity"
MARKETPLACE="atensecurity"
RECORD=".thoth-skills-installed"
TAB="$(printf '\t')"

usage() {
	cat <<'EOF'
Install the Thoth agent skills.

  sh install.sh [options]

Which agents (default: every agent found on this machine):
  --agent claude|codex|all   install for Claude Code, Codex, or both
  --claude-via plugin|copy   Claude Code only. plugin: add the official
                             marketplace with the `claude` CLI (the default when
                             `claude` is on PATH; updates keep working).
                             copy: copy checked skill folders into
                             ~/.claude/skills (the default when it is not)
  --project                  install for this repository only
                             (./.agents/skills, ./.claude/skills)
  --dir <path>               copy into this skills directory and nothing else

Which version (default: the latest release):
  --ref vX.Y.Z               install this release
  --track-main               install the unreleased main branch. It has no
                             checksums, so nothing is verified

An enterprise kit you were sent (never downloaded by this script):
  --kit <path>               also install the skills in the kit's skills/
                             folder. <path> is the kit archive or its unpacked
                             folder; it is checked against its KIT_FILES.sha256
  --kit-sha256 <sha256>      the archive's SHA-256 that Aten sent you
                             separately; needed for an archive unless
                             <archive>.sha256 sits beside it
  --kit-only                 install only the kit's skills (no download)

Other:
  --uninstall                remove what this script recorded; with --kit-only,
                             only what came from a kit
  --dry-run                  check everything and say what would be done;
                             write nothing
  -h, --help                 this text

Environment: THOTH_SKILLS_REF (as --ref), THOTH_SKILLS_DIR (as --dir).
EOF
}

say() { printf '%s\n' "$*"; }

die() {
	printf 'thoth-skills: %s\n' "$*" >&2
	exit 1
}

usage_error() {
	printf 'thoth-skills: %s\nRun with --help for the options.\n' "$*" >&2
	exit 2
}

have() { command -v "$1" >/dev/null 2>&1; }

# --- small helpers -----------------------------------------------------------

sha256_of() {
	if have sha256sum; then
		sha256sum "$1" | cut -d ' ' -f 1
	elif have shasum; then
		shasum -a 256 "$1" | cut -d ' ' -f 1
	else
		die "sha256sum or shasum is required to check what is installed"
	fi
}

is_sha256() {
	[ "${#1}" -eq 64 ] || return 1
	case "$1" in *[!0-9a-f]*) return 1 ;; esac
	return 0
}

# vX.Y.Z, digits only.
is_release_tag() {
	case "$1" in v[0-9]*) ;; *) return 1 ;; esac
	_rest="${1#v}"
	case "$_rest" in *[!0-9.]* | *..* | .* | *.) return 1 ;; esac
	_dots="$(printf '%s' "$_rest" | tr -cd '.')"
	[ "${#_dots}" -eq 2 ]
}

# thoth-<lowercase letters, digits, hyphens>
is_skill_name() {
	case "$1" in thoth-?*) ;; *) return 1 ;; esac
	case "$1" in *[!a-z0-9-]*) return 1 ;; esac
	return 0
}

# A path inside an archive or a manifest: relative, no "..", no odd characters.
is_safe_relative() {
	case "$1" in
	"" | /* | *\\* | ../* | */../* | */.. | .. | *//*) return 1 ;;
	esac
	return 0
}

absolute() {
	case "$1" in
	/*) printf '%s\n' "$1" ;;
	*) printf '%s\n' "$(pwd)/$1" ;;
	esac
}

fetch() {
	# fetch <url> <output file>; no credential is ever sent.
	if have curl; then
		curl -fsSL --proto "$PROTO" "$1" -o "$2" </dev/null 2>/dev/null
	elif have wget; then
		wget -q "$1" -O "$2" </dev/null 2>/dev/null
	else
		die "curl or wget is required"
	fi
}

# --- the record of what was installed ----------------------------------------
# <dir>/.thoth-skills-installed: one line per folder, "<name><TAB><kind><TAB><detail>".
# kind is release, main or kit.

plain_record() { [ -f "$1/$RECORD" ] && [ ! -L "$1/$RECORD" ]; }

recorded_kind() {
	plain_record "$1" || return 0
	while IFS="$TAB" read -r _n _k _d; do
		[ "$_n" = "$2" ] && printf '%s\n' "$_k"
	done <"$1/$RECORD"
	return 0
}

recorded_names() {
	# recorded_names <dir> [kit|public]
	plain_record "$1" || return 0
	while IFS="$TAB" read -r _n _k _d; do
		is_skill_name "$_n" || continue
		case "${2:-}:$_k" in
		kit:kit | public:release | public:main | :*) printf '%s\n' "$_n" ;;
		esac
	done <"$1/$RECORD"
	return 0
}

# The record is never appended to or copied onto: the new one is written beside it under a name
# nobody chose, then renamed over it. A rename replaces a link; it does not write through one.
commit_record() {
	if [ -L "$1/$RECORD" ] || { [ -e "$1/$RECORD" ] && [ ! -f "$1/$RECORD" ]; }; then
		die "$1/$RECORD is not a plain file. Nothing more was written."
	fi
	if [ -s "$TMP/record.new" ]; then
		_new="$(mktemp "$1/.thoth-skills-rec.XXXXXX")"
		cat "$TMP/record.new" >"$_new"
		mv -f "$_new" "$1/$RECORD"
	else
		rm -f "$1/$RECORD"
	fi
}

# record_without <dir> <name>: the record's other lines, in $TMP/record.new.
record_without() {
	: >"$TMP/record.new"
	plain_record "$1" || return 0
	while IFS="$TAB" read -r _n _k _d; do
		[ "$_n" = "$2" ] || printf '%s\t%s\t%s\n' "$_n" "$_k" "$_d" >>"$TMP/record.new"
	done <"$1/$RECORD"
	return 0
}

unrecord() {
	plain_record "$1" || return 0
	record_without "$1" "$2"
	commit_record "$1"
}

record() {
	# record <dir> <name> <kind> <detail>
	record_without "$1" "$2"
	printf '%s\t%s\t%s\n' "$2" "$3" "$4" >>"$TMP/record.new"
	commit_record "$1"
}

# --- where skills may be written -------------------------------------------------------------

# under_root <root> <relative path>: sets SAFE_PATH to the real path of <root>/<relative path>.
# Returns 1, with the reason in SAFE_WHY, when the root cannot be read or when a part of the
# relative path is a symbolic link or not a folder: a link there could send writes anywhere.
under_root() {
	SAFE_PATH=""
	SAFE_WHY=""
	_cur="$(cd -P "$1" 2>/dev/null && pwd -P)" || {
		SAFE_WHY="$1 cannot be read"
		return 1
	}
	_cur="${_cur%/}"
	_oldifs="$IFS"
	IFS=/
	# shellcheck disable=SC2086 # split on "/" on purpose
	set -- $2
	IFS="$_oldifs"
	for _part in "$@"; do
		_cur="$_cur/$_part"
		if [ -L "$_cur" ]; then
			SAFE_WHY="$_cur is a symbolic link"
			return 1
		fi
		if [ -e "$_cur" ] && [ ! -d "$_cur" ]; then
			SAFE_WHY="$_cur is not a folder"
			return 1
		fi
	done
	SAFE_PATH="$_cur"
}

# named_dir <absolute path>: the same for a directory the person named themselves (--dir). Folders
# above it are theirs to arrange; the directory itself, and anything in the path that does not
# exist yet, must not be a link.
named_dir() {
	SAFE_PATH=""
	SAFE_WHY=""
	_cur="$1"
	while [ "${_cur%/}" != "$_cur" ] && [ "$_cur" != "/" ]; do _cur="${_cur%/}"; done
	case "/$_cur/" in */../* | */./*)
		SAFE_WHY="$1 has '.' or '..' in it; give the path itself"
		return 1
		;;
	esac
	if [ -L "$_cur" ]; then
		SAFE_WHY="$_cur is a symbolic link"
		return 1
	fi
	_rest=""
	while [ ! -d "$_cur" ]; do
		if [ -L "$_cur" ]; then
			SAFE_WHY="$_cur is a symbolic link"
			return 1
		fi
		if [ -e "$_cur" ]; then
			SAFE_WHY="$_cur is not a folder"
			return 1
		fi
		_rest="/${_cur##*/}$_rest"
		_cur="${_cur%/*}"
		[ -n "$_cur" ] || _cur="/"
	done
	_cur="$(cd -P "$_cur" 2>/dev/null && pwd -P)" || {
		SAFE_WHY="$1 cannot be read"
		return 1
	}
	SAFE_PATH="${_cur%/}$_rest"
}

# check_target <dir>: refuse a directory this script should not read or write as it stands.
check_target() {
	[ ! -L "$1" ] || die "$1 is a symbolic link; this script does not write through links. Nothing was written."
	[ -e "$1" ] || return 0
	[ -d "$1" ] || die "$1 is not a folder. Nothing was written."
	if [ -L "$1/$RECORD" ] || { [ -e "$1/$RECORD" ] && [ ! -f "$1/$RECORD" ]; }; then
		die "$1/$RECORD is a symbolic link or not a plain file; this script does not read or write through links. Remove it and run this again. Nothing was written."
	fi
	for _stray in "$1"/.thoth-skills-new* "$1"/.thoth-skills-rec*; do
		[ ! -L "$_stray" ] || die "$_stray is a symbolic link where this script keeps its working files. Remove it and run this again. Nothing was written."
	done
}

kind_of_source() {
	case "$1" in
	kit) echo "an enterprise kit" ;;
	*) echo "the public skills" ;;
	esac
}

# --- the public release ------------------------------------------------------

resolve_latest() {
	_url="$BASE/releases/latest"
	_eff=""
	if have curl; then
		_eff="$(curl -fsSL --proto "$PROTO" -o /dev/null -w '%{url_effective}' "$_url" </dev/null 2>/dev/null)" || _eff=""
	elif have wget; then
		_eff="$(wget -q -S -O /dev/null "$_url" 2>&1 </dev/null | sed -n 's/^ *[Ll]ocation: *//p' | tr -d '\r' | tail -n 1)" || _eff=""
	else
		die "curl or wget is required"
	fi
	_tag="${_eff##*/releases/tag/}"
	if [ "$_tag" = "$_eff" ] || ! is_release_tag "$_tag"; then
		die "could not find the latest release at $_url. GitHub did not answer, or is limiting requests from this network. Nothing was installed. Name a release yourself with --ref vX.Y.Z; they are listed at https://github.com/$REPO/releases"
	fi
	printf '%s\n' "$_tag"
}

# Refuse an archive listing that could write outside one top folder. Prints that folder.
check_listing() {
	# check_listing <file with one entry per line> <what>
	_top=""
	while IFS= read -r _entry; do
		[ -n "$_entry" ] || continue
		is_safe_relative "$_entry" || die "$2 holds an unsafe path ('$_entry'). Nothing was installed."
		_first="${_entry%%/*}"
		[ -n "$_top" ] || _top="$_first"
		[ "$_first" = "$_top" ] || die "$2 holds more than one top folder ('$_top' and '$_first'). Nothing was installed."
	done <"$1"
	case "$_top" in
	"" | .* | *[!A-Za-z0-9._-]*) die "$2 has an unexpected layout. Nothing was installed." ;;
	esac
	printf '%s\n' "$_top"
}

# Refuse links, devices and anything else that is not a plain file or folder.
check_plain_tree() {
	# check_plain_tree <dir> <what>
	_odd="$(find "$1" ! -type f ! -type d | head -n 1)"
	[ -z "$_odd" ] || die "$2 holds something that is not a plain file or folder (${_odd#"$1"/}). Nothing was installed."
	_odd="$(find "$1" -type f -links +1 | head -n 1)"
	[ -z "$_odd" ] || die "$2 holds a hard link (${_odd#"$1"/}). Nothing was installed."
}

# Sets REL_SRC (a folder of thoth-* skill folders), REL_NAMES, REL_KIND and REL_DETAIL.
stage_release() {
	have tar || die "tar is required"
	mkdir "$TMP/release" "$TMP/release/x"
	if [ "$TRACK_MAIN" -eq 1 ]; then
		REL_KIND="main"
		REL_DETAIL="main branch, not verified"
		fetch "$BASE/archive/refs/heads/main.tar.gz" "$TMP/release/skills.tar.gz" ||
			die "could not download the main branch of github.com/$REPO. Nothing was installed."
		say "Downloaded the main branch. It is not a release and has no checksum: nothing was verified beyond the HTTPS connection."
	else
		if [ -z "$REF" ]; then
			REF="$(resolve_latest)"
			say "Latest release: $REF"
		fi
		_rel="$BASE/releases/download/$REF"
		_archive="thoth-skills-${REF#v}.tar.gz"
		fetch "$_rel/checksums.txt" "$TMP/release/checksums.txt" ||
			die "release $REF has no checksums.txt, or could not be reached, so it cannot be verified. Nothing was installed. Releases from 0.1.19 on carry checksums; choose one with --ref vX.Y.Z (https://github.com/$REPO/releases)."
		_want=""
		while read -r _sum _file; do
			[ "${_file#\*}" = "$_archive" ] && _want="$_sum"
		done <"$TMP/release/checksums.txt"
		is_sha256 "$_want" || die "checksums.txt of release $REF does not list $_archive. Nothing was installed."
		fetch "$_rel/$_archive" "$TMP/release/skills.tar.gz" ||
			die "could not download $_archive from release $REF. Nothing was installed."
		_got="$(sha256_of "$TMP/release/skills.tar.gz")"
		[ "$_got" = "$_want" ] ||
			die "checksum mismatch for $_archive: checksums.txt lists $_want, the download is $_got. Nothing was installed."
		REL_KIND="release"
		REL_DETAIL="$REF"
		say "Verified $_archive against checksums.txt of release $REF (sha256 $_got)."
	fi

	tar -tzf "$TMP/release/skills.tar.gz" >"$TMP/release/listing" 2>/dev/null ||
		die "the downloaded archive cannot be read. Nothing was installed."
	_top="$(check_listing "$TMP/release/listing" "the downloaded archive")"
	tar -xzf "$TMP/release/skills.tar.gz" -C "$TMP/release/x" 2>/dev/null ||
		die "the downloaded archive cannot be unpacked. Nothing was installed."
	check_plain_tree "$TMP/release/x" "the downloaded archive"

	REL_SRC="$TMP/release/x/$_top/skills"
	REL_NAMES=""
	for _skill in "$REL_SRC"/thoth-*; do
		[ -f "$_skill/SKILL.md" ] || continue
		_name="${_skill##*/}"
		is_skill_name "$_name" || continue
		REL_NAMES="$REL_NAMES $_name"
	done
	[ -n "$REL_NAMES" ] || die "the download holds no Thoth skills. Nothing was installed."
}

# --- the enterprise kit ------------------------------------------------------

# Sets KIT_SRC (a folder of thoth-* skill folders built from checked files only), KIT_NAMES and KIT_DETAIL.
stage_kit() {
	_kit="$KIT"
	[ -e "$_kit" ] || die "no kit at $_kit. Give --kit the kit archive or its unpacked folder."
	mkdir "$TMP/kit" "$TMP/kit/x" "$TMP/kit/stage"
	if [ -f "$_kit" ]; then
		# Every checksum the person has is checked: the one they passed, and the file beside the archive.
		_beside=""
		if [ -f "$_kit.sha256" ]; then
			read -r _beside _ <"$_kit.sha256" || true
			is_sha256 "$_beside" || die "$_kit.sha256 does not start with a SHA-256 (64 lowercase hex characters). Nothing was installed."
		fi
		[ -n "$KIT_SHA256$_beside" ] ||
			die "the kit archive's SHA-256 is needed to check it. Pass the value Aten sent you separately with --kit-sha256, or put the archive's .sha256 file beside it. Nothing was installed."
		[ -z "$KIT_SHA256" ] || is_sha256 "$KIT_SHA256" ||
			die "--kit-sha256 is not a SHA-256 (64 lowercase hex characters). Nothing was installed."
		_got="$(sha256_of "$_kit")"
		for _want in $KIT_SHA256 $_beside; do
			[ "$_got" = "$_want" ] ||
				die "the kit archive does not match its SHA-256: expected $_want, the file is $_got. Do not use this archive; ask Aten for the kit again. Nothing was installed."
		done
		if [ -n "$KIT_SHA256" ]; then
			say "Verified the kit archive against the value given with --kit-sha256."
		else
			say "Verified the kit archive against $_kit.sha256 (compare that value with the one Aten sent you separately)."
		fi
		have unzip || die "unzip is required to open the kit archive. Unpack it yourself and give --kit the folder."
		unzip -Z1 "$_kit" >"$TMP/kit/listing" 2>/dev/null </dev/null ||
			die "the kit archive cannot be read as a zip file. Unpack it yourself and give --kit the folder."
		_top="$(check_listing "$TMP/kit/listing" "the kit archive")"
		unzip -q "$_kit" -d "$TMP/kit/x" >/dev/null 2>&1 </dev/null ||
			die "the kit archive cannot be unpacked. Nothing was installed."
		_root="$TMP/kit/x/$_top"
	else
		[ -z "$KIT_SHA256" ] ||
			usage_error "--kit-sha256 is the checksum of the kit archive, and --kit names a folder, so it cannot be checked here. Give --kit the archive itself, or leave --kit-sha256 out. Nothing was installed."
		_root="$(absolute "$_kit")"
		if [ ! -f "$_root/KIT_FILES.sha256" ] && [ -f "$_root/thoth-enterprise-kit/KIT_FILES.sha256" ]; then
			_root="$_root/thoth-enterprise-kit"
		fi
	fi
	if [ ! -f "$_root/KIT_FILES.sha256" ] || [ -L "$_root/KIT_FILES.sha256" ]; then
		die "$_kit has no KIT_FILES.sha256, so it cannot be checked. Nothing was installed."
	fi
	_odd="$(find "$_root" -type l | head -n 1)"
	[ -z "$_odd" ] || die "the kit holds a symbolic link (${_odd#"$_root"/}); a kit holds plain files only. Nothing was installed."

	_count=0
	KIT_NAMES=""
	while IFS= read -r _line; do
		[ -n "$_line" ] || continue
		_sum="${_line%% *}"
		_path="${_line#*  }"
		if ! is_sha256 "$_sum" || [ "$_path" = "$_line" ] || ! is_safe_relative "$_path"; then
			die "KIT_FILES.sha256 has a line this script cannot read. Nothing was installed."
		fi
		[ -f "$_root/$_path" ] || die "the kit is missing $_path, which KIT_FILES.sha256 lists. Nothing was installed."
		_got="$(sha256_of "$_root/$_path")"
		[ "$_got" = "$_sum" ] ||
			die "the kit does not match its KIT_FILES.sha256: $_path was changed after the kit was built. Do not use this kit; ask Aten for it again. Nothing was installed."
		_count=$((_count + 1))
		case "$_path" in
		skills/thoth-*/*)
			_name="${_path#skills/}"
			_name="${_name%%/*}"
			is_skill_name "$_name" || continue
			_rest="${_path#skills/"$_name"/}"
			mkdir -p "$TMP/kit/stage/$_name/$(dirname "$_rest")"
			cp "$_root/$_path" "$TMP/kit/stage/$_name/$_rest"
			case " $KIT_NAMES " in *" $_name "*) ;; *) KIT_NAMES="$KIT_NAMES $_name" ;; esac
			;;
		esac
	done <"$_root/KIT_FILES.sha256"
	[ "$_count" -gt 0 ] || die "KIT_FILES.sha256 lists no files. Nothing was installed."
	_listsum="$(sha256_of "$_root/KIT_FILES.sha256")"
	KIT_DETAIL="KIT_FILES.sha256 $(printf '%s' "$_listsum" | cut -c 1-12)"
	say "Verified the kit: $_count files match KIT_FILES.sha256."
	[ -f "$_kit" ] || say "That shows the folder is complete and unchanged since the kit was built. Where it came from rests on the archive's SHA-256, which Aten sends separately: compare it before you unpack a kit."

	_kept=""
	for _name in $KIT_NAMES; do
		if [ -f "$TMP/kit/stage/$_name/SKILL.md" ]; then
			_kept="$_kept $_name"
		fi
	done
	KIT_NAMES="$_kept"
	KIT_SRC="$TMP/kit/stage"
	[ -n "$KIT_NAMES" ] || say "This kit carries no skills: there is nothing to install from it."
}

# --- checks before anything is written ---------------------------------------

# preflight <dir> <kind: public|kit> <names...>
preflight() {
	_dir="$1"
	_kind="$2"
	shift 2
	for _name in "$@"; do
		[ -L "$_dir/$_name" ] && die "$_dir/$_name is a symbolic link; this script does not write through links. Nothing was written."
		_was="$(recorded_kind "$_dir" "$_name")"
		case "$_kind:$_was" in
		public:kit)
			die "$_name in $_dir came from an enterprise kit, and the public skills now carry a skill with the same name. One will not replace the other. Nothing was written. Remove the kit's copy first (--uninstall --kit-only), or keep it and tell Aten support."
			;;
		kit:release | kit:main)
			die "$_name in $_dir came from the public skills, and the kit carries a skill with the same name. One will not replace the other. Nothing was written. Tell Aten support; the two sets are meant to have different names."
			;;
		kit:)
			[ ! -e "$_dir/$_name" ] ||
				die "$_dir/$_name already exists and this script has no record of installing it. Move it away, then run this again. Nothing was written."
			;;
		esac
	done
}

# --- writing -----------------------------------------------------------------

# install_set <dir> <source folder> <kind> <detail> <label> <names...>
install_set() {
	_dir="$1"
	_src="$2"
	_kind="$3"
	_detail="$4"
	_label="$5"
	shift 5
	mkdir -p "$_dir"
	# A skill this script installed earlier from the same kind of source, and that the source no longer carries.
	_group="public"
	[ "$_kind" = "kit" ] && _group="kit"
	for _old in $(recorded_names "$_dir" "$_group"); do
		case " $* " in *" $_old "*) continue ;; esac
		[ -L "$_dir/$_old" ] || rm -rf "${_dir:?}/$_old"
		unrecord "$_dir" "$_old"
		printf '  %-34s %-34s %s\n' "$_old" "removed: no longer in $_label" "$_dir/$_old" >>"$TMP/summary"
	done
	for _name in "$@"; do
		[ ! -L "$_dir/$_name" ] || die "$_dir/$_name is a symbolic link; this script does not write through links."
		_stage="$(mktemp -d "$_dir/.thoth-skills-new.XXXXXX")"
		cp -R "$_src/$_name" "$_stage/$_name"
		rm -rf "${_dir:?}/$_name"
		mv "$_stage/$_name" "$_dir/$_name"
		rmdir "$_stage"
		record "$_dir" "$_name" "$_kind" "$_detail"
		printf '  %-34s %-34s %s\n' "$_name" "$_label" "$_dir/$_name" >>"$TMP/summary"
	done
}

plan_set() {
	# plan_set <dir> <label> <names...>
	_dir="$1"
	_label="$2"
	shift 2
	for _name in "$@"; do
		printf '  %-34s %-34s %s\n' "$_name" "$_label" "$_dir/$_name" >>"$TMP/summary"
	done
}

claude_cli() {
	say "+ claude $*"
	claude "$@" </dev/null
}

claude_has_plugin() {
	have claude || return 1
	claude plugin list --json </dev/null 2>/dev/null | grep -q "\"$PLUGIN\""
}

# The source Claude Code already holds for this marketplace name, as "<repo>" or "<repo>#<ref>". Prints
# nothing when it holds none, or when the CLI's answer cannot be read (the add then decides, as before).
claude_marketplace_source() {
	_entry=$(claude plugin marketplace list --json </dev/null 2>/dev/null | tr -d '\n\r\t ' |
		sed -n 's/.*{\([^{}]*"name":"'"$MARKETPLACE"'"[^{}]*\)}.*/\1/p')
	[ -n "$_entry" ] || return 0
	_repo=$(printf '%s' "$_entry" | sed -n 's/.*"repo":"\([^"]*\)".*/\1/p')
	_ref=$(printf '%s' "$_entry" | sed -n 's/.*"ref":"\([^"]*\)".*/\1/p')
	if [ -z "$_repo" ]; then
		printf 'another source'
		return 0
	fi
	printf '%s' "$_repo${_ref:+#$_ref}"
}

# Claude Code refuses to add a marketplace whose name it already holds from another source or version.
# Find that out before anything is written, in a dry run too.
claude_marketplace_check() {
	_want="$REPO"
	[ -z "$REF" ] || [ "$REF_GIVEN" -eq 0 ] || _want="$REPO#$REF"
	_have=$(claude_marketplace_source)
	[ -n "$_have" ] || return 0
	[ "$_have" != "$_want" ] || return 0
	case "$_have" in
	"$REPO#"*) _keep="with --ref ${_have#*#}" ;;
	"$REPO") _keep="without --ref" ;;
	*) _keep="" ;;
	esac
	die "Claude Code already has the marketplace $MARKETPLACE from $_have, and this run asks for $_want. Claude Code does not change a marketplace's source in place, so nothing was written. To switch: run 'claude plugin marketplace remove $MARKETPLACE' (this also uninstalls the Thoth plugin and deletes its saved options), then run this again.${_keep:+ To keep what Claude Code has: run this again $_keep.}"
}

claude_plugin_install() {
	_source="$REPO"
	[ -z "$REF" ] || [ "$REF_GIVEN" -eq 0 ] || _source="$REPO#$REF"
	_scope=""
	[ "$PROJECT" -eq 0 ] || _scope="project"
	if [ "$DRY_RUN" -eq 1 ]; then
		say "Would run: claude plugin marketplace add $_source${_scope:+ --scope $_scope}"
		say "Would run: claude plugin install $PLUGIN${_scope:+ --scope $_scope}"
		say "Would run: claude plugin update $PLUGIN${_scope:+ --scope $_scope}"
		return 0
	fi
	say "Claude Code: installing the Thoth plugin from its marketplace with the claude CLI."
	# shellcheck disable=SC2086 # the scope is two words or none
	claude_cli plugin marketplace add "$_source" ${_scope:+--scope $_scope} ||
		die "Claude Code refused the marketplace $_source (its message is above). Nothing was copied. If it says the source does not match, the marketplace is already added from another source or version: run 'claude plugin marketplace remove $MARKETPLACE' (this also uninstalls the Thoth plugin and deletes its saved options), then this again. To copy the skills instead, use --claude-via copy."
	# shellcheck disable=SC2086
	claude_cli plugin install "$PLUGIN" ${_scope:+--scope $_scope} ||
		die "Claude Code could not install $PLUGIN (its message is above). To copy the skills instead, use --claude-via copy."
	# shellcheck disable=SC2086
	claude_cli plugin update "$PLUGIN" ${_scope:+--scope $_scope} ||
		die "Claude Code could not update $PLUGIN (its message is above)."
}

# --- uninstall ---------------------------------------------------------------

uninstall_dir() {
	_dir="$1"
	check_target "$_dir"
	_group=""
	[ "$KIT_ONLY" -eq 0 ] || _group="kit"
	_any=0
	for _name in $(recorded_names "$_dir" "$_group"); do
		_any=1
		if [ "$DRY_RUN" -eq 1 ]; then
			say "  would remove $_dir/$_name"
			continue
		fi
		if [ -L "$_dir/$_name" ]; then
			say "  left $_dir/$_name: it is a symbolic link, and this script does not delete through links"
			continue
		fi
		rm -rf "${_dir:?}/$_name"
		say "  removed $_dir/$_name"
		unrecord "$_dir" "$_name"
	done
	[ "$_any" -eq 1 ] || say "  nothing recorded in $_dir"
	for _left in "$_dir"/thoth-*; do
		[ -d "$_left" ] || continue
		_name="${_left##*/}"
		[ -z "$(recorded_kind "$_dir" "$_name")" ] || continue
		say "  left $_left: this script has no record of installing it (delete the folder yourself if you want it gone)"
	done
}

do_uninstall() {
	say "Removing the Thoth skills this script recorded$([ "$KIT_ONLY" -eq 0 ] || printf ' from an enterprise kit'):"
	[ -z "$CUSTOM_DIR" ] || uninstall_dir "$CUSTOM_DIR"
	[ -z "$CODEX_DIR" ] || uninstall_dir "$CODEX_DIR"
	[ -z "$CLAUDE_DIR" ] || uninstall_dir "$CLAUDE_DIR"
	if [ "$CLAUDE_SELECTED" -eq 1 ] && [ "$KIT_ONLY" -eq 0 ] && [ "$CLAUDE_VIA" != "copy" ] && claude_has_plugin; then
		if [ "$DRY_RUN" -eq 1 ]; then
			say "  would run: claude plugin uninstall $PLUGIN"
		else
			_scope=""
			[ "$PROJECT" -eq 0 ] || _scope="project"
			# shellcheck disable=SC2086 # the scope is two words or none
			claude_cli plugin uninstall "$PLUGIN" ${_scope:+--scope $_scope} || die "Claude Code could not uninstall $PLUGIN (its message is above)."
			say "  The marketplace entry is kept. To remove it too: claude plugin marketplace remove $MARKETPLACE"
		fi
	fi
}

# --- main --------------------------------------------------------------------

main() {
	AGENT=""
	CLAUDE_VIA=""
	PROJECT=0
	CUSTOM_DIR="${THOTH_SKILLS_DIR:-}"
	REF="${THOTH_SKILLS_REF:-}"
	REF_GIVEN=0
	[ -z "$REF" ] || REF_GIVEN=1
	TRACK_MAIN=0
	KIT=""
	KIT_SHA256=""
	KIT_ONLY=0
	UNINSTALL=0
	DRY_RUN=0

	while [ $# -gt 0 ]; do
		case "$1" in
		--agent)
			[ $# -ge 2 ] || usage_error "--agent needs claude, codex or all"
			AGENT="$2"
			shift
			;;
		--claude-via)
			[ $# -ge 2 ] || usage_error "--claude-via needs plugin or copy"
			CLAUDE_VIA="$2"
			shift
			;;
		--project) PROJECT=1 ;;
		--dir)
			[ $# -ge 2 ] || usage_error "--dir needs a path"
			CUSTOM_DIR="$2"
			shift
			;;
		--ref)
			if [ $# -lt 2 ] || [ -z "$2" ]; then
				usage_error "--ref needs a release, for example v0.1.19"
			fi
			REF="$2"
			REF_GIVEN=1
			shift
			;;
		--track-main) TRACK_MAIN=1 ;;
		--kit)
			[ $# -ge 2 ] || usage_error "--kit needs the path of the kit archive or its unpacked folder"
			KIT="$2"
			shift
			;;
		--kit-sha256)
			[ $# -ge 2 ] || usage_error "--kit-sha256 needs the archive's SHA-256"
			KIT_SHA256="$2"
			shift
			;;
		--kit-only) KIT_ONLY=1 ;;
		--uninstall) UNINSTALL=1 ;;
		--dry-run) DRY_RUN=1 ;;
		-h | --help)
			usage
			exit 0
			;;
		*) usage_error "unknown option $1" ;;
		esac
		shift
	done

	case "$AGENT" in "" | claude | codex | all) ;; *) usage_error "--agent takes claude, codex or all" ;; esac
	case "$CLAUDE_VIA" in "" | plugin | copy) ;; *) usage_error "--claude-via takes plugin or copy" ;; esac
	case "$KIT" in http://* | https://* | ftp://* | s3://*)
		usage_error "--kit takes a file or folder on this machine, never a URL. Download the kit the way Aten told you, check its SHA-256, then pass its path."
		;;
	esac
	[ "$KIT_ONLY" -eq 0 ] || [ -n "$KIT" ] || [ "$UNINSTALL" -eq 1 ] || usage_error "--kit-only needs --kit <path>"
	[ -z "$KIT_SHA256" ] || [ -n "$KIT" ] || usage_error "--kit-sha256 needs --kit <path>"
	if [ -n "$REF" ]; then
		case "$REF" in [0-9]*) REF="v$REF" ;; esac
		is_release_tag "$REF" ||
			usage_error "--ref takes a release such as v0.1.19 (got '$REF'). To install the unreleased main branch, without verification, use --track-main."
		[ "$TRACK_MAIN" -eq 0 ] || usage_error "--ref and --track-main cannot be used together"
	fi
	if [ "$UNINSTALL" -eq 1 ]; then
		[ -z "$KIT$KIT_SHA256" ] || usage_error "--uninstall removes what was recorded and reads no kit; leave out --kit and --kit-sha256 (use --kit-only to remove only a kit's skills)"
		if [ "$REF_GIVEN" -ne 0 ] || [ "$TRACK_MAIN" -ne 0 ]; then
			usage_error "--uninstall downloads nothing; leave out --ref and --track-main"
		fi
	elif [ "$KIT_ONLY" -eq 1 ]; then
		if [ "$REF_GIVEN" -ne 0 ] || [ "$TRACK_MAIN" -ne 0 ]; then
			usage_error "--kit-only installs nothing from a release, so --ref (or THOTH_SKILLS_REF) and --track-main would be ignored; leave them out"
		fi
	fi
	if [ -n "$CUSTOM_DIR" ]; then
		[ "$AGENT" != "all" ] || usage_error "--dir copies into one directory; use it without --agent all"
		[ "$CLAUDE_VIA" != "plugin" ] || usage_error "--dir copies into one directory; it cannot be combined with --claude-via plugin"
		[ "$PROJECT" -eq 0 ] || usage_error "--dir and --project cannot be used together"
		_given="$CUSTOM_DIR"
		# "./folder" means the same as "folder"; any other '.' or '..' is still refused.
		while [ "${CUSTOM_DIR#./}" != "$CUSTOM_DIR" ]; do CUSTOM_DIR="${CUSTOM_DIR#./}"; done
		[ -n "$CUSTOM_DIR" ] || die "$_given is this folder itself; give the path of the skills folder. Nothing was written."
		CUSTOM_DIR="$(absolute "$CUSTOM_DIR")"
		named_dir "$CUSTOM_DIR" || die "$SAFE_WHY; this script does not write through links. Nothing was written."
		CUSTOM_DIR="$SAFE_PATH"
	fi

	# Where the release comes from. The override exists for this script's tests.
	BASE="https://github.com/$REPO"
	PROTO="=https"
	if [ -n "${THOTH_SKILLS_RELEASES_URL:-}" ]; then
		case "$THOTH_SKILLS_RELEASES_URL" in
		https://*) ;;
		http://127.0.0.1:* | http://localhost:*) PROTO="=http,https" ;;
		*) die "THOTH_SKILLS_RELEASES_URL must be an https:// address" ;;
		esac
		BASE="${THOTH_SKILLS_RELEASES_URL%/}"
		say "Note: THOTH_SKILLS_RELEASES_URL is set; downloading from $BASE instead of github.com/$REPO."
	fi

	TMP="$(mktemp -d 2>/dev/null || mktemp -d -t thoth-skills)"
	trap 'rm -rf "$TMP"' EXIT
	trap 'exit 1' INT TERM HUP
	: >"$TMP/summary"

	# Which agents, and where their skills go.
	CODEX_DIR=""
	CLAUDE_DIR=""
	CLAUDE_SELECTED=0
	_base="$HOME"
	[ "$PROJECT" -eq 0 ] || _base="$(pwd)"
	_unsafe="this script does not write through links, because a link there can send files anywhere. Nothing was written. If the link is yours and you mean it, name the real directory with --dir"
	if [ -z "$CUSTOM_DIR" ]; then
		_found=""
		_claude=0
		_codex=0
		case "$AGENT" in
		claude) _claude=1 ;;
		codex) _codex=1 ;;
		all)
			_claude=1
			_codex=1
			;;
		*)
			if have claude; then
				_claude=1
				_found="$_found Claude Code (claude is on PATH);"
			elif [ -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" ]; then
				_claude=1
				_found="$_found Claude Code (${CLAUDE_CONFIG_DIR:-$HOME/.claude} exists);"
			fi
			if have codex; then
				_codex=1
				_found="$_found Codex (codex is on PATH);"
			elif [ -d "${CODEX_HOME:-$HOME/.codex}" ]; then
				_codex=1
				_found="$_found Codex (${CODEX_HOME:-$HOME/.codex} exists);"
			fi
			if [ -n "$_found" ]; then
				say "Found:${_found%;}. Choose yourself with --agent claude|codex|all."
			else
				_codex=1
				say "Found neither Claude Code nor Codex. Using ~/.agents/skills, which Codex and other Agent Skills readers load. Choose yourself with --agent claude|codex|all."
			fi
			;;
		esac
		if [ "$_codex" -eq 1 ]; then
			under_root "$_base" ".agents/skills" || die "$SAFE_WHY; $_unsafe."
			CODEX_DIR="$SAFE_PATH"
		fi
		if [ "$_claude" -eq 1 ]; then
			CLAUDE_SELECTED=1
			if [ -z "$CLAUDE_VIA" ]; then
				CLAUDE_VIA="copy"
				! have claude || CLAUDE_VIA="plugin"
				CLAUDE_VIA_CHOSEN="auto"
			fi
			[ "$CLAUDE_VIA" != "plugin" ] || have claude ||
				usage_error "--claude-via plugin needs the claude CLI on PATH. Install Claude Code, or use --claude-via copy."
			[ "$CLAUDE_VIA" != "plugin" ] || [ "$TRACK_MAIN" -eq 0 ] ||
				say "Note: the Claude Code marketplace already follows the repository's main branch; --track-main changes nothing for the plugin."
			# Where copies for Claude Code go: its skills folder. With the plugin and no kit, nothing is
			# written there, so a folder this script will not write to is only left alone.
			if [ "$PROJECT" -eq 0 ] && [ -n "${CLAUDE_CONFIG_DIR:-}" ]; then
				named_dir "$(absolute "$CLAUDE_CONFIG_DIR")/skills" && _ok=1 || _ok=0
			else
				under_root "$_base" ".claude/skills" && _ok=1 || _ok=0
			fi
			if [ "$_ok" -eq 1 ]; then
				CLAUDE_DIR="$SAFE_PATH"
			elif [ "$CLAUDE_VIA" = "plugin" ] && [ -z "$KIT" ]; then
				say "Note: $SAFE_WHY, so this script will not look there for skills it copied earlier."
			else
				die "$SAFE_WHY; $_unsafe."
			fi
		elif [ -n "$CLAUDE_VIA" ]; then
			usage_error "--claude-via applies to Claude Code; add --agent claude or --agent all"
		fi
	fi
	: "${CLAUDE_VIA_CHOSEN:=given}"

	if [ "$UNINSTALL" -eq 1 ]; then
		do_uninstall
		exit 0
	fi

	WANT_PUBLIC=1
	[ "$KIT_ONLY" -eq 0 ] || WANT_PUBLIC=0
	PUBLIC_PLUGIN=0
	PUBLIC_COPY_CLAUDE=0
	if [ "$CLAUDE_SELECTED" -eq 1 ] && [ "$WANT_PUBLIC" -eq 1 ]; then
		if [ "$CLAUDE_VIA" = "plugin" ]; then PUBLIC_PLUGIN=1; else PUBLIC_COPY_CLAUDE=1; fi
	fi
	if [ "$PUBLIC_COPY_CLAUDE" -eq 1 ] && claude_has_plugin; then
		die "Claude Code already has the Thoth plugin ($PLUGIN). Copying the same skills into $CLAUDE_DIR would load every skill twice. Nothing was written. Keep the plugin (drop --claude-via copy), or remove it first: claude plugin uninstall $PLUGIN"
	fi

	[ "$PUBLIC_PLUGIN" -eq 0 ] || claude_marketplace_check

	# Read and check both sources before writing anything.
	KIT_NAMES=""
	KIT_SRC=""
	KIT_DETAIL=""
	[ -z "$KIT" ] || stage_kit
	REL_NAMES=""
	REL_SRC=""
	REL_KIND=""
	REL_DETAIL=""
	NEED_RELEASE=0
	if [ "$WANT_PUBLIC" -eq 1 ]; then
		if [ -n "$CUSTOM_DIR" ] || [ -n "$CODEX_DIR" ] || [ "$PUBLIC_COPY_CLAUDE" -eq 1 ]; then NEED_RELEASE=1; fi
	fi
	[ "$NEED_RELEASE" -eq 0 ] || stage_release

	for _name in $KIT_NAMES; do
		case " $REL_NAMES " in *" $_name "*)
			die "the kit and the public skills both carry a skill named $_name. One will not replace the other, so nothing was written. Tell Aten support; the two sets are meant to have different names. To install only the public skills, run this without --kit."
			;;
		esac
	done
	for _dir in "$CUSTOM_DIR" "$CODEX_DIR" "$CLAUDE_DIR"; do
		[ -z "$_dir" ] || check_target "$_dir"
	done
	REL_LABEL="public release $REL_DETAIL"
	[ "$REL_KIND" != "main" ] || REL_LABEL="public $REL_DETAIL"
	KIT_LABEL="enterprise kit ($KIT_DETAIL)"
	for _dir in "$CUSTOM_DIR" "$CODEX_DIR" "$CLAUDE_DIR"; do
		[ -n "$_dir" ] || continue
		if [ -n "$REL_NAMES" ] && { [ "$_dir" != "$CLAUDE_DIR" ] || [ "$PUBLIC_COPY_CLAUDE" -eq 1 ]; }; then
			# shellcheck disable=SC2086 # names are checked: one word each
			preflight "$_dir" public $REL_NAMES
		fi
		if [ -n "$KIT_NAMES" ]; then
			# shellcheck disable=SC2086
			preflight "$_dir" kit $KIT_NAMES
		fi
	done

	# The plugin first: it is the one step this script cannot check in advance, and a run that fails
	# there must not leave copies behind.
	if [ "$PUBLIC_PLUGIN" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then claude_plugin_install; fi

	for _dir in "$CUSTOM_DIR" "$CODEX_DIR" "$CLAUDE_DIR"; do
		[ -n "$_dir" ] || continue
		if [ -n "$REL_NAMES" ] && { [ "$_dir" != "$CLAUDE_DIR" ] || [ "$PUBLIC_COPY_CLAUDE" -eq 1 ]; }; then
			if [ "$DRY_RUN" -eq 1 ]; then
				# shellcheck disable=SC2086
				plan_set "$_dir" "$REL_LABEL" $REL_NAMES
			else
				# shellcheck disable=SC2086
				install_set "$_dir" "$REL_SRC" "$REL_KIND" "$REL_DETAIL" "$REL_LABEL" $REL_NAMES
			fi
		fi
		if [ -n "$KIT_NAMES" ]; then
			if [ "$DRY_RUN" -eq 1 ]; then
				# shellcheck disable=SC2086
				plan_set "$_dir" "$KIT_LABEL" $KIT_NAMES
			else
				# shellcheck disable=SC2086
				install_set "$_dir" "$KIT_SRC" kit "$KIT_DETAIL" "$KIT_LABEL" $KIT_NAMES
			fi
		fi
	done

	if [ "$PUBLIC_PLUGIN" -eq 1 ]; then
		# Copies of the public skills from an earlier run would load beside the plugin: remove the ones this script recorded.
		for _old in $([ -z "$CLAUDE_DIR" ] || recorded_names "$CLAUDE_DIR" public); do
			if [ "$DRY_RUN" -eq 1 ]; then
				say "Would remove $CLAUDE_DIR/$_old: Claude Code gets the public skills from the plugin."
				continue
			fi
			[ -L "$CLAUDE_DIR/$_old" ] || rm -rf "${CLAUDE_DIR:?}/$_old"
			unrecord "$CLAUDE_DIR" "$_old"
			printf '  %-34s %-34s %s\n' "$_old" "removed: the plugin replaces it" "$CLAUDE_DIR/$_old" >>"$TMP/summary"
		done
		[ "$DRY_RUN" -eq 0 ] || claude_plugin_install
		_how="Claude Code marketplace $REPO"
		[ "$REF_GIVEN" -eq 0 ] || _how="$_how at $REF"
		printf '  %-34s %-34s %s\n' "thoth (plugin: every public skill)" "$_how" "kept by Claude Code (claude plugin list)" >>"$TMP/summary"
	fi

	say ""
	if [ ! -s "$TMP/summary" ]; then
		say "Nothing to install."
		exit 0
	fi
	if [ "$DRY_RUN" -eq 1 ]; then
		say "Dry run: nothing was written. This is what would be installed:"
	else
		say "Installed:"
	fi
	printf '  %-34s %-34s %s\n' "SKILL" "FROM" "WHERE"
	cat "$TMP/summary"
	say ""
	if [ "$PUBLIC_PLUGIN" -eq 1 ]; then
		if [ "$CLAUDE_VIA_CHOSEN" = "auto" ]; then
			if [ "$DRY_RUN" -eq 1 ]; then
				say "Claude Code: the claude CLI is on PATH, so the public skills would be installed as the official plugin, not copied."
			else
				say "Claude Code: the claude CLI is on PATH, so the public skills were installed as the official plugin, not copied."
			fi
		fi
		if [ "$REF_GIVEN" -eq 1 ]; then
			say "  The marketplace is pinned to $REF. Update: claude plugin marketplace remove $MARKETPLACE, then run this again with a newer --ref."
		else
			say "  Claude Code follows the repository's main branch, as its marketplace does. Update: claude plugin update $PLUGIN"
		fi
		say "  Uninstall: claude plugin uninstall $PLUGIN (or this script with --uninstall)"
		say "  A copy checked against checksums.txt instead: --claude-via copy"
	fi
	if [ -n "$REL_NAMES" ] || [ -n "$KIT_NAMES" ]; then
		say "Copied skills: run this script again to update them, and with --uninstall to remove them (--uninstall --kit-only removes only the kit's)."
		say "Each directory's $RECORD file lists what this script put there."
	fi
	[ "$DRY_RUN" -eq 1 ] || say "Start a new session in your agent, then ask, for example: \"Put my agent's tools behind Thoth.\""
}

main "$@"
