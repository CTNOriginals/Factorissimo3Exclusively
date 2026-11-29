# Prints the changelog entries of one version as markdown, for the GitHub release notes.
# Usage: awk -v version="1.2.3" -f changelog-notes.awk changelog.txt
#
# State:
#   inside - the current lines belong to the requested version
#   found  - the requested version was found

function starts_with(str, prefix) {
	return substr(str, 1, length(prefix)) == prefix
}

# A line of dashes separates the versions
starts_with($0, "---") {
	inside = 0
	next
}

starts_with($0, "Version: ") {
	inside = (substr($0, length("Version: ") + 1) == version)
	if (inside) found = 1
	next
}

!inside || starts_with($0, "Date: ") { next }

# Entry: "    - text"
starts_with($0, "    - ") {
	print "- " substr($0, length("    - ") + 1)
	next
}

# Continuation of an entry: "      text"
starts_with($0, "      ") {
	print "  " substr($0, length("      ") + 1)
	next
}

# Category: "  Changes:"
starts_with($0, "  ") {
	category = substr($0, 3)
	sub(/:$/, "", category)
	if (printed) print ""
	print "### " category
	printed = 1
}

END {
	if (!found) {
		print "changelog-notes: no changelog entry for version " version > "/dev/stderr"
		exit 1
	}
}
