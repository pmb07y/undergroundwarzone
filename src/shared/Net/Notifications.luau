--!strict
-- Remote de avisos servidor → cliente: Remotes.Ui.Notify con { kind, text }.

local Net = require(script.Parent.Net)

export type Kind = "Info" | "Success" | "Warning" | "Danger"

export type Payload = { kind: Kind, text: string }

local Notifications = {
	Domain = "Ui",
	Name = "Notify",
	Kinds = { Info = true, Success = true, Warning = true, Danger = true } :: { [string]: boolean },
}

function Notifications.remote(): RemoteEvent
	return Net.event(Notifications.Domain, Notifications.Name)
end

-- Valida lo que llega al cliente (viene del servidor, pero se comprueba igual).
function Notifications.parse(payload: unknown): Payload?
	if type(payload) ~= "table" then
		return nil
	end
	local raw = payload :: { [string]: unknown }
	if type(raw.kind) ~= "string" or not Notifications.Kinds[raw.kind :: string] or type(raw.text) ~= "string" then
		return nil
	end
	return { kind = raw.kind :: Kind, text = raw.text :: string }
end

return Notifications
