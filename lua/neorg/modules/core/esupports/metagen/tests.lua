local tests = require("neorg.tests")

describe("core.esupports.metagen tests", function()
    local neorg = tests.neorg_with("core.esupports.metagen", {})
    local metagen = neorg.modules.loaded_modules["core.esupports.metagen"]

    -- Two instants, one in northern-hemisphere summer and one in winter, so a zone with DST is
    -- exercised in both of its states no matter what day the suite happens to run on.
    local summer = 1787925600 -- 2026-08-28T14:00:00Z
    local winter = 1768485600 -- 2026-01-15T14:00:00Z

    --- Points the process at another timezone.
    --- LuaJIT's `os.date` goes through `localtime_r`, which only reads `TZ` once per process.
    --- `os.time` goes through `mktime`, which re-reads it, so call that to make the change stick.
    ---@param tz string? #A POSIX TZ string, or nil to go back to the machine default.
    local function set_timezone(tz)
        vim.env.TZ = tz
        os.time({ year = 2000, month = 1, day = 1 })
    end

    describe("timestamps", function()
        local original_tz = vim.env.TZ

        after_each(function()
            set_timezone(original_tz)
            metagen.config.public.timezone = "local"
        end)

        -- POSIX rule strings rather than zone names, so the cases don't depend on tzdata being
        -- installed. Each table is { TZ, expected summer stamp, expected winter stamp }.
        local cases = {
            -- Northern hemisphere, DST in summer.
            { "CST6CDT,M3.2.0,M11.1.0", "2026-08-28T09:00:00-0500", "2026-01-15T08:00:00-0600" },
            -- Southern hemisphere, DST in winter.
            { "NZST-12NZDT,M9.5.0,M4.1.0/3", "2026-08-29T02:00:00+1200", "2026-01-16T03:00:00+1300" },
            -- Half-hour offset, no DST.
            { "IST-5:30", "2026-08-28T19:30:00+0530", "2026-01-15T19:30:00+0530" },
            { "UTC0", "2026-08-28T14:00:00+0000", "2026-01-15T14:00:00+0000" },
        }

        for _, case in ipairs(cases) do
            local tz, expected_summer, expected_winter = unpack(case)

            it("carries the offset in effect at the time for TZ=" .. tz, function()
                set_timezone(tz)

                assert.equal(expected_summer, metagen.private.get_timestamp(summer))
                assert.equal(expected_winter, metagen.private.get_timestamp(winter))
            end)
        end

        it("ignores the local timezone when configured for utc", function()
            set_timezone("CST6CDT,M3.2.0,M11.1.0")
            metagen.config.public.timezone = "utc"

            assert.equal("2026-08-28T14:00:00+0000", metagen.private.get_timestamp(summer))
        end)

        it("omits the offset when configured for implicit-local", function()
            set_timezone("CST6CDT,M3.2.0,M11.1.0")
            metagen.config.public.timezone = "implicit-local"

            assert.equal("2026-08-28T09:00:00", metagen.private.get_timestamp(summer))
        end)
    end)
end)
