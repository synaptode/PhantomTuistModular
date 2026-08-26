if test -d "/opt/homebrew/bin/"; then
	PATH="/opt/homebrew/bin/:${PATH}"
fi

export PATH
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
YML="${SCRIPT_DIR}/.swiftlint.yml"

if command -v swiftlint >/dev/null 2>&1; then
	swiftlint --config "${YML}"
else
	echo "warning: SwiftLint not installed, please run 'brew install swiftlint'"
fi
