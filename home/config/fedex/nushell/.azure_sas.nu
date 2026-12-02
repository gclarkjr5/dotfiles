# Refresh the Azure SAS tokens in yazi's vfs.toml (active and commented-out entries).
# Usage: refresh-sas [--days 7] [--file ~/.config/yazi/vfs.toml]
# User-delegation SAS tokens (--as-user) are limited to 7 days by Azure.
def refresh-sas [
    --days (-d): int = 7
    --file (-f): path = "~/.config/yazi/vfs.toml"
] {
    if $days < 1 or $days > 7 {
        error make { msg: "--days must be between 1 and 7 (Azure limit for user-delegation SAS)" }
    }

    let file = ($file | path expand)
    let expiry = ((date now) + ($days * 1day) | format date "%Y-%m-%d") + "T00:00Z"
    let raw = (open --raw $file)
    let lines = ($raw | lines)

    # Tag each sas_token line with its "account/container" key (container precedes account_name in each block)
    mut container = ""
    mut account = ""
    mut keys = []
    for line in $lines {
        let l = ($line | str replace -r '^#\s*' '')
        let c = ($l | parse -r '^container = "(?<v>[^"]*)"')
        let a = ($l | parse -r '^account_name = "(?<v>[^"]*)"')
        if ($c | is-not-empty) { $container = $c.0.v }
        if ($a | is-not-empty) { $account = $a.0.v }
        if ($l | str starts-with 'sas_token = ') {
            $keys = ($keys | append { account: $account, container: $container })
        } else {
            $keys = ($keys | append [null])
        }
    }

    let targets = ($keys | compact | uniq)
    print $"Refreshing ($targets | length) SAS tokens, expiry ($expiry)"

    let tokens = ($targets | par-each {|t|
        let r = (^az storage container generate-sas --account-name $t.account -n $t.container --permissions rl --expiry $expiry --https-only --auth-mode login --as-user -o tsv | complete)
        let token = ($r.stdout | str trim | str trim --char '"')
        if $r.exit_code != 0 or ($token | is-empty) {
            print -e $"(ansi red)FAILED(ansi reset) ($t.account)/($t.container): ($r.stderr | str trim)"
            { ...$t, token: null }
        } else {
            print $"(ansi green)ok(ansi reset) ($t.account)/($t.container)"
            { ...$t, token: $token }
        }
    })

    let new_lines = ($lines | zip $keys | each {|p|
        let line = $p.0
        let k = $p.1
        if $k == null { return $line }
        let t = ($tokens | where account == $k.account and container == $k.container | first)
        if $t.token == null { return $line }
        let prefix = if ($line | str starts-with '#') { "# " } else { "" }
        $"($prefix)sas_token = \"($t.token)\""
    })

    let failed = ($tokens | where token == null | length)
    let tmp = $"($file).tmp"
    ($new_lines | str join "\n") + "\n" | save -f $tmp
    mv -f $tmp $file
    print $"Updated ($tokens | length | $in - $failed) tokens in ($file)"
    if $failed > 0 { print -e $"(ansi yellow)($failed) failed; old tokens kept(ansi reset)" }
}
