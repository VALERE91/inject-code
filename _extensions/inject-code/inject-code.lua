-- tools/filters/include-code.lua

-- Helper function to read the entire file content
local function read_file(path)
  local file = io.open(path, "r")
  if not file then return nil end
  local content = file:read("*all")
  file:close()
  return content
end

-- Helper function to detect language from file extension
local function detect_language(path)
  local ext = path:match("^.+(%..+)$")
  if ext == ".c" or ext == ".h" then return "c"
  elseif ext == ".rs" then return "rust"
  elseif ext == ".py" then return "python"
  elseif ext == ".sh" then return "bash"
  else return "text" end
end

-- The Shortcode Function
function inject_code(args, kwargs)
  -- 1. Parse Arguments
  local src = kwargs["src"] or args[1]
  local tag = kwargs["tag"]
  local lang = kwargs["lang"]
  
  -- Validate inputs
  if not src then
    return pandoc.Strong { pandoc.Str("Error: 'src' attribute is required for include-code.") }
  end
  
  -- Auto-detect language if not provided
  if not lang then
    lang = detect_language(src)
  end

  -- 2. Read the Source File
  local content = read_file(src)
  if not content then
    return pandoc.Strong { pandoc.Str("Error: File not found: " .. src) }
  end

  -- 3. Extract the Anchored Region
  -- If a tag is provided, extract; otherwise, return the whole file
  local snippet = content
  
  if tag then
    -- Regex explanation:
    -- We look for the start anchor, capture everything in between, and stop at the end anchor.
    -- Pattern supports C/Rust style "//" and Hash style "#" comments.
    
    -- Escape the tag for Lua pattern matching
    local safe_tag = tag:gsub("-", "%%-")
    
    -- Pattern: Start Anchor (flexible whitespace) -> Content -> End Anchor
    -- Note: Lua patterns are limited, so we iterate lines for robustness
    
    local lines = {}
    local capturing = false
    local found_tag = false
    local min_indent = 999
    
    for line in content:gmatch("([^\r\n]*)\r?\n?") do
      -- Check for Start Anchor
      if line:match("ANCHOR:%s*" .. safe_tag .. "%s*$") then
        capturing = true
        found_tag = true
      -- Check for End Anchor
      elseif line:match("ANCHOR_END:%s*" .. safe_tag .. "%s*$") then
        capturing = false
      -- Capture content
      elseif capturing then
        table.insert(lines, line)
        
        -- Calculate indentation (ignore empty lines)
        if line:match("%S") then
          local indent = line:match("^(%s*)")
          if #indent < min_indent then
            min_indent = #indent
          end
        end
      end
    end
    
    if not found_tag then
      return pandoc.Strong { pandoc.Str("Error: Anchor '" .. tag .. "' not found in " .. src) }
    end
    
    -- 4. Dedent and Join
    if min_indent == 999 then min_indent = 0 end -- Handle case of all empty lines
    
    local processed_lines = {}
    for _, line in ipairs(lines) do
      -- Remove the common indentation
      if #line >= min_indent then
        table.insert(processed_lines, string.sub(line, min_indent + 1))
      else
        table.insert(processed_lines, "") -- Preserve empty lines
      end
    end
    
    snippet = table.concat(processed_lines, "\n")
  end

  -- 5. Return the CodeBlock
  return pandoc.CodeBlock(snippet, pandoc.Attr("", {lang}, {}))
end

-- Register the shortcode
return {
  ["inject-code"] = inject_code
}