local cmd = require("cmd")

function PLUGIN:PackageInstalled(ctx)
    local ok, output = pcall(cmd.exec, "gh extension list")
    local versions_by_repo = {}

    if ok and output then
        for line in output:gmatch("[^\r\n]+") do
            local _, repo, version = line:match("^([^\t]+)\t([^\t]+)\t?(.*)$")
            if repo and repo ~= "" then
                versions_by_repo[repo] = (version ~= "" and version) or "installed"
            end
        end
    end

    local packages = {}
    if ctx.packages and #ctx.packages > 0 then
        for _, pkg in ipairs(ctx.packages) do
            local version = versions_by_repo[pkg.name]
            if version then
                table.insert(packages, { name = pkg.name, state = "installed", version = version })
            else
                table.insert(packages, { name = pkg.name, state = "missing" })
            end
        end
    else
        for repo, version in pairs(versions_by_repo) do
            table.insert(packages, { name = repo, state = "installed", version = version })
        end
    end

    return { packages = packages }
end
