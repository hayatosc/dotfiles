local cmd = require("cmd")

function PLUGIN:PackageInstall(ctx)
    for _, pkg in ipairs(ctx.packages) do
        if ctx.dry_run then
            print("would install gh extension " .. pkg.name)
        else
            cmd.exec('gh extension install "$EXTENSION"', {
                env = { EXTENSION = pkg.name },
            })
        end
    end
end
