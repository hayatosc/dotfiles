local cmd = require("cmd")

local function extension_name(repo)
    return repo:match("/gh%-(.+)$") or repo:match("/(.+)$") or repo
end

function PLUGIN:PackageUpgrade(ctx)
    for _, pkg in ipairs(ctx.packages) do
        local name = extension_name(pkg.name)
        if ctx.dry_run then
            print("would upgrade gh extension " .. pkg.name)
        else
            cmd.exec('gh extension upgrade "$EXTENSION"', {
                env = { EXTENSION = name },
            })
        end
    end
end
