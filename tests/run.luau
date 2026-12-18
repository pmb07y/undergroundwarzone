--!strict
-- Punto de entrada de los tests: lune run tests/run

local process = require("@lune/process")
local TestUtil = require("./TestUtil")

require("./TokenBucket.spec")
require("./Validate.spec")
require("./Signal.spec")
require("./SessionRegistry.spec")
require("./MapLayout.spec")

local failed = TestUtil.run()
process.exit(if failed > 0 then 1 else 0)
