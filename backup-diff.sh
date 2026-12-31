#!/usr/bin/env bash
[[ "${0}" != "${BASH_SOURCE[0]}" ]] && THIS_FILE="${BASH_SOURCE[0]}" || THIS_FILE="${0}"
THIS_DIR=$(realpath "$(dirname ${THIS_FILE})")

source "$THIS_DIR/.profile"

usage() {
    printLine "Usage: " "$THIS_FILE -b <backup-dir> -s <source-dir> -r"
    printLine

    printHeader "Options:"
    printLine "  -s, --source-dir DIR" "        # Source git repository (default: current directory)"
    printLine "  -b, --backup-dir DIR" "        # Backup directory (required)"
    printLine "  -r, --restore" "               # Restore files from backup directory to source directory"
    printLine "  -h, --help" "                  # Show this help message"
    printLine
    printHeader "Backup mode:"
    printLine "  Fetches origin/main, finds all files that differ from origin/main,"
    printLine "  and copies them into the backup directory while preserving the"
    printLine "  directory structure."
    printLine
    printHeader "Restore mode:"
    printLine "  Copies all files from the backup directory back into the source"
    printLine "  directory while preserving the directory structure."
    printLine
    printHeader "Examples:"
    printLine "  Backup:"
    printLine "    $(basename "$0") -b /tmp/backup"
    printLine
    printLine "  Backup from another repo:"
    printLine "    $(basename "$0") -s /path/to/repo -b /tmp/backup"
    printLine
    printLine "  Restore:"
    printLine "    $(basename "$0") -s /path/to/repo -b /tmp/backup -r"
    printLine
}

SOURCE_DIR="$(realpath .)"
BACKUP_DIR=$(realpath ../backup)
RESTORE=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -s|--source-dir)
            SOURCE_DIR="$(realpath "$2")"
            shift 2
            ;;
        -b|--backup-dir)
            BACKUP_DIR="$(realpath "$2")"
            shift 2
            ;;
        -r|--restore)
            RESTORE=true
            shift
            ;;
        *)
            echo "Unknown argument: $1" >&2
            usage
            exit 1
            ;;
    esac
done

printHeader "Backup directory: '" "${BACKUP_DIR}" "'"
if [[ -z "${BACKUP_DIR}" ]]; then
    failThisScript "--backup-dir is required"
fi

if [[ ! -d "${SOURCE_DIR}" ]]; then
    failThisScript "Source directory does not exist: ${SOURCE_DIR}"
fi

restore_files() {
    printHeader "Restoring files from: " "${BACKUP_DIR}" " to: " "'${SOURCE_DIR}'"

    if [[ ! -d "${BACKUP_DIR}" ]]; then
        failThisScript "Backup directory does not exist: ${BACKUP_DIR}"
    fi

    (
        pushDir "${BACKUP_DIR}"

        find . -type f | while read -r file; do
            dest="${SOURCE_DIR}/${file#./}"

            mkdir -p "$(dirname "${dest}")"
            cp -p "${file}" "${dest}"

            printLine "Restored: " "${file#./}"
        done
        popDir
    )
}

backup_files() {
    printHeader "Source repository: " "${SOURCE_DIR}" "Backup directory: " "${BACKUP_DIR}"

    rm -rf "${BACKUP_DIR}"
    mkdir -p "${BACKUP_DIR}"

    (
        pushDir "${SOURCE_DIR}"

        git rev-parse --git-dir >/dev/null 2>&1 || {
            failThisScript "Source directory is not a git repository: ${SOURCE_DIR}"
        }

        printHeader "Fetching origin..."
        git fetch origin

        printHeader "Finding files different on " "$SOURCE_DIR" " from origin/main..."

        git diff --name-only origin/main -- | while read -r file; do
            [[ -f "${file}" ]] || continue

            target="${BACKUP_DIR}/${file}"

            mkdir -p "$(dirname "${target}")"
            cp -p "${file}" "${target}"

            printLine "Backed up: " "${file}"
        done
    )
}

if ${RESTORE}; then
    restore_files
else
    backup_files
fi
