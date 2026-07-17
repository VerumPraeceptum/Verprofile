--!strict

export type Guard = (current: any, incoming: any) -> (boolean | any)?

local DataType = {}
DataType.__index = DataType

function DataType.new(key: string)
	return setmetatable({
		_key = key :: string,
		_value = nil :: any,
		_guards = {} :: { Guard },
		_listeners = {} :: { (any) -> () },
		_write = nil :: ((path: { string }, value: any) -> ())?,
	}, DataType)
end

function DataType:OnUpdate(guard: Guard)
	table.insert(self._guards, guard)
end

function DataType:Changed(fn: (any) -> ())
	table.insert(self._listeners, fn)
end

function DataType:_run(current: any, incoming: any): (boolean, any)
	local resolved: any = incoming
	for _, guard in ipairs(self._guards) do
		local r: any = guard(current, resolved)
		if r == false then return false, current end
		if r ~= nil then resolved = r end
	end
	return true, resolved
end

function DataType:_emit(value: any)
	for _, fn in ipairs(self._listeners) do
		fn(value)
	end
end

function DataType:_inject(write: (path: { string }, value: any) -> ())
	self._write = write
end

function DataType:_clone(): any
	error(self._key .. " must implement _clone")
end

function DataType:_getDefault(): any
	error(self._key .. " must implement _getDefault")
end

function DataType:_load(_: any)
	error(self._key .. " must implement _load")
end

return DataType
