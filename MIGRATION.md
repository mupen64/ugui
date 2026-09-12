Migration guide for updating user code away from a ugui version.

## 3.1.2 -> 3.2.0

### Environment simplification

ugui no longer requires an injected environment. This removes a layer of indirection and allows simplifying user code. 

`ugui.STATIC_ENV`, `UguiClipboardGetDelegate`, `UguiClipboardSetDelegate`, `UguiClipboard`, `UguiVKeycodes` have been removed.

```diff
---@module "ugui"
ugui = dofile(path_root .. 'build\\ugui-amalgamated.lua')

-ugui.STATIC_ENV = {
-    clipboard = {
-        get = function()
-            return clipboard.get('text')
-        end,
-        set = function(text)
-            clipboard.set('text', text)
-        end,
-    },
-}
```

```diff
-ugui.keycodes.VK_F1
+Mupen.VKeycodes.VK_F1
```

If you're using ugui in a non-Mupen environment, you'll have to implement the global API yourself.

### `carrousel_button.text` clobbering

If you were smuggling `text` into `carrousel_button` controls, you'll have to remove it because it'll get clobbered.
