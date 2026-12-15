# Picks the best matches of an fzf query and groups them by how well they
# match. Reads the matching lines, best score first, then the file of all
# lines; prints `limit` of them at most, in the order of the file within each
# group:
#   1. every word of the query starts a word of the line
#   2. every word is in the line
#   3. some word only matches letter by letter
# Usage: fzf --filter "$q" <file | QUERY="$q" awk -v limit=N -f rank.awk - file

function plain(line) {
    gsub(/\033\[[0-9;]*m/, "", line)
    return line
}

# The group of a line for a single word. An upper case letter in the word
# makes case matter, as in fzf.
function word_group(line, word,    rest, at, before, group) {
    if (word == tolower(word)) line = tolower(line)
    group = 3
    before = " "
    rest = line
    while ((at = index(rest, word)) > 0) {
        if (at > 1) before = substr(rest, at - 1, 1)
        if (before !~ /[[:alnum:]]/ || word !~ /^[[:alnum:]]/) return 1
        group = 2
        before = substr(rest, at, 1)
        rest = substr(rest, at + 1)
    }
    return group
}

# The group of a line for the query: that of its worst word, where words
# joined by `|` count as the best of them.
function line_group(line,    i, g, worst, best) {
    sub(/^[^\t]*\t/, "", line)
    worst = 1
    for (i = 1; i <= count; i++) {
        g = word_group(line, words[i])
        best = (either[i] && best < g) ? best : g
        if (!either[i + 1] && best > worst) worst = best
    }
    return worst
}

BEGIN {
    query = ENVIRON["QUERY"]
    gsub(/\\ /, "\001", query) # a space within a word
    n = split(query, terms, / +/)
    for (i = 1; i <= n; i++) {
        word = terms[i]
        if (word == "|") { joined = 1; continue }
        if (word == "" || word ~ /^!/) continue
        sub(/^[\047^]+/, "", word)
        if (length(word) > 1) sub(/[\047$]$/, "", word)
        gsub(/\001/, " ", word)
        if (word == "") continue
        words[++count] = word
        if (joined && count > 1) either[count] = 1
        joined = 0
    }
}

NR == FNR {
    key = plain($0)
    g = line_group(key)
    found[g, ++size[g]] = key
    next
}

FNR == 1 {
    for (g = 1; g <= 3; g++)
        for (i = 1; i <= size[g] && picked < limit; i++) {
            group[found[g, i]] = g
            picked++
        }
}

{
    key = plain($0)
    if (key in group) {
        g = group[key]
        out[g, ++lines[g]] = $0
    }
}

END {
    for (g = 1; g <= 3; g++)
        for (i = 1; i <= lines[g]; i++) print out[g, i]
}
