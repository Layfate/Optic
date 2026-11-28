--!strict
-- Lightweight lexical masking, not a Luau parser. Offsets and newlines survive masking.
local Lexer = {}

local function longOpen(source: string, index: number): (number?, number?)
    if string.byte(source, index) ~= 91 then return nil, nil end
    local cursor = index + 1
    while string.byte(source, cursor) == 61 do cursor += 1 end
    if string.byte(source, cursor) == 91 then return cursor - index - 1, cursor - index + 1 end
    return nil, nil
end

local function skipLong(source: string, index: number): number?
    local level, width = longOpen(source, index)
    if level == nil or not width then return nil end
    local _, finish = string.find(source, "]" .. string.rep("=", level) .. "]", index + width, true)
    return if finish then finish + 1 else #source + 1
end

local skipQuoted
skipQuoted = function(source: string, index: number, depth: number): number
    if depth > 64 then return #source + 1 end
    local quote, cursor = string.sub(source, index, index), index + 1
    while cursor <= #source do
        local ch = string.sub(source, cursor, cursor)
        if ch == "\\" then cursor += 2
        elseif ch == quote then return cursor + 1
        elseif quote == "`" and ch == "{" then
            local braces = 1
            cursor += 1
            while cursor <= #source and braces > 0 do
                local inner = string.sub(source, cursor, cursor)
                if string.sub(source, cursor, cursor + 1) == "--" then
                    cursor = skipLong(source, cursor + 2) or (string.find(source, "\n", cursor, true) or (#source + 1))
                elseif inner == '"' or inner == "'" or inner == "`" then cursor = skipQuoted(source, cursor, depth + 1)
                elseif inner == "[" then cursor = skipLong(source, cursor) or (cursor + 1)
                elseif inner == "{" then braces += 1; cursor += 1
                elseif inner == "}" then braces -= 1; cursor += 1
                else cursor += 1 end
            end
        else cursor += 1 end
    end
    return #source + 1
end

-- Copies plain runs in one piece and only stops at characters that can open
-- a comment or literal. Masked regions keep their newlines so lines stay exact.
function Lexer.mask(source: string): string
    local pieces, count = {}, 0
    local index, size = 1, #source
    local function push(piece: string)
        count += 1
        pieces[count] = piece
    end
    local function blank(first: number, last: number)
        push((string.gsub(string.sub(source, first, last), "[^\n]", " ")))
    end
    while index <= size do
        local special = string.find(source, "[%-%[\"'`]", index)
        if not special then
            push(string.sub(source, index))
            break
        end
        if special > index then push(string.sub(source, index, special - 1)) end
        index = special
        local byte = string.byte(source, index)
        if byte == 45 then -- "-"
            if string.byte(source, index + 1) == 45 then
                local longEnd = skipLong(source, index + 2)
                if longEnd then
                    blank(index, longEnd - 1)
                    index = longEnd
                else
                    local finish = (string.find(source, "\n", index, true) or (size + 1)) - 1
                    blank(index, finish)
                    index = finish + 1
                end
            else
                push("-")
                index += 1
            end
        elseif byte == 91 then -- "["
            local longEnd = skipLong(source, index)
            if longEnd then
                blank(index, longEnd - 1)
                index = longEnd
            else
                push("[")
                index += 1
            end
        else
            -- Mask whole interpolations, including expressions and nested literals.
            local finish = skipQuoted(source, index, 0)
            blank(index, math.min(size, finish - 1))
            index = finish
        end
    end
    return table.concat(pieces)
end

function Lexer.tokens(source: string)
    local masked = Lexer.mask(source)
    local tokens, count = {}, 0
    local index, line = 1, 1
    while true do
        -- Skip horizontal whitespace in one search; newlines stop it to count lines.
        local start = string.find(masked, "[^ \t\r\v\f]", index)
        if not start then break end
        if string.byte(masked, start) == 10 then
            line += 1
            index = start + 1
        else
            local _, finish = string.find(masked, "^[%a_][%w_]*", start)
            finish = finish or start
            count += 1
            tokens[count] = {value = string.sub(masked, start, finish), line = line}
            index = finish + 1
        end
    end
    return tokens
end

return Lexer
