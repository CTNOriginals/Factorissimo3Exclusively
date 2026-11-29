# Prints the changelog with its unreleased entry headed by a version and a date.
# Fails when the top entry is not the unreleased one, or has no lines yet.
# Usage: awk -v version="1.2.3" -v date="2026-01-31" -f changelog-stamp.awk changelog.txt
#
# State:
#   entries    - the number of version lines seen, so 1 is the top entry
#   unreleased - the top entry has the version placeholder
#   changes    - the number of change lines of the top entry

function starts_with(str, prefix) {
	return substr(str, 1, length(prefix)) == prefix
}

starts_with($0, "Version: ") {
	entries++
	if (entries == 1 && $0 == "Version: $(VERSION)") {
		unreleased = 1
		print "Version: " version
		print "Date: " date
		next
	}
}

# A date the unreleased entry already has is replaced, factorio only allows one
entries == 1 && starts_with($0, "Date: ") { next }

entries == 1 && starts_with($0, "    - ") { changes++ }

{ print }

END {
	if (!unreleased) {
		print "changelog-stamp: the top entry is not headed \"Version: $(VERSION)\"" > "/dev/stderr"
		exit 1
	}
	if (!changes) {
		print "changelog-stamp: the unreleased entry has no changes to release" > "/dev/stderr"
		exit 1
	}
}
