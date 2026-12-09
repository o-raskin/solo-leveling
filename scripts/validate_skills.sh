#!/usr/bin/env bash
set -euo pipefail

ROOT="${ROOT:-$(pwd)}"
SKILLS_DIR="${SKILLS_DIR:-${ROOT}/.agents/skills}"
failed=0

fail() {
  printf 'skill validation: %s\n' "$1" >&2
  failed=1
}

if [[ ! -d "${SKILLS_DIR}" ]]; then
  fail "missing skills directory: ${SKILLS_DIR}"
  exit 1
fi

while IFS= read -r metadata_file; do
  fail "unexpected local metadata file: ${metadata_file}"
done < <(find "${SKILLS_DIR}" -name '.DS_Store' -type f)

while IFS= read -r skill_dir; do
  [[ "${skill_dir}" == "${SKILLS_DIR}" ]] && continue

  skill_name="$(basename "${skill_dir}")"
  skill_md="${skill_dir}/SKILL.md"
  openai_yaml="${skill_dir}/agents/openai.yaml"

  [[ -f "${skill_md}" ]] || fail "${skill_name}: missing SKILL.md"
  [[ -f "${openai_yaml}" ]] || fail "${skill_name}: missing agents/openai.yaml"

  if [[ -f "${skill_md}" ]]; then
    first_line="$(sed -n '1p' "${skill_md}")"
    [[ "${first_line}" == "---" ]] || fail "${skill_name}: SKILL.md must start with YAML frontmatter"
    grep -q '^name: ' "${skill_md}" || fail "${skill_name}: SKILL.md missing name frontmatter"
    grep -q '^description: ' "${skill_md}" || fail "${skill_name}: SKILL.md missing description frontmatter"
  fi

  if [[ -f "${openai_yaml}" ]]; then
    grep -q '^display_name: ' "${openai_yaml}" || fail "${skill_name}: openai.yaml missing display_name"
    grep -q '^short_description: ' "${openai_yaml}" || fail "${skill_name}: openai.yaml missing short_description"
    grep -q '^default_prompt: ' "${openai_yaml}" || fail "${skill_name}: openai.yaml missing default_prompt"
  fi

  while IFS= read -r file; do
    case "${file#${skill_dir}/}" in
      SKILL.md|agents/openai.yaml|references/*|scripts/*) ;;
      *) fail "${skill_name}: unexpected bundled file ${file#${skill_dir}/}" ;;
    esac
  done < <(find "${skill_dir}" -type f)

  if [[ -d "${skill_dir}/scripts" ]]; then
    while IFS= read -r script_file; do
      [[ -x "${script_file}" ]] || fail "${skill_name}: script is not executable: ${script_file#${skill_dir}/}"
    done < <(find "${skill_dir}/scripts" -type f)
  fi
done < <(find "${SKILLS_DIR}" -mindepth 1 -maxdepth 1 -type d | sort)

if [[ "${failed}" -ne 0 ]]; then
  exit 1
fi

printf 'skill validation: ok\n'
