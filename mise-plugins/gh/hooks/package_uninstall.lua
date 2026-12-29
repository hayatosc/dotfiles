local cmd = require("cmd")

local function extension_name(repo)
    return repo:match("/gh%-(.+)$") or repo:match("/(.+)$") or repo
end

function PLUGIN:PackageUninstall(ctx)
    for _, pkg in ipairs(ctx.packages) do
        local name = extension_name(pkg.name)
        cmd.exec('gh extension remove "$EXTENSION"', {
            env = { EXTENSION = name },
        })
    end
end
