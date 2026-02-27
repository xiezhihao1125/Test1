function utf8.charSize(char)
	if not char then return 0
	elseif char > 240 then return 4
	elseif char > 225 then return 3
	elseif char > 192 then return 2
	else return 1 end
end

function utf8.sub(str, first, last)
	local num = last - first + 1

	local firstIndex = 1
	while first > 1 do
		local char = string.byte(str, first)
		firstIndex = firstIndex + utf8.charSize(char)
		first = first - 1
	end

	local lastIndex = firstIndex
	while num > 0 and lastIndex <= #str do
		local char = string.byte(str, lastIndex)
		lastIndex = lastIndex + utf8.charSize(char)
		num = num - 1
	end

	return string.sub(str, firstIndex, lastIndex - 1)
end