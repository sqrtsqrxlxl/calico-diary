# Plain Tasks syntax, version 0.1

The file is UTF-8 plain text. The app understands the syntax in `scratchpad.txt` without converting it. Its first example list is named **My Day**, and the explicit reference to it uses that name too. The bundled copy is an editable, unsaved preview until you open or create an actual file.

```text
<Todo-List>

Home

===Errands===
==Shopping==
=Today=
[] Buy tea; due 2026-11-03 12:00:00 GMT+0; notify 2026-11-03 08:00:00;
-> [] Brew tea; ***;
# This comment stays in the file.

---

Work

===Ideas===
{Home/1/1/1 | "Brew tea"} -> [] Write about tea
```

| Syntax | Meaning |
| --- | --- |
| `<Todo-List>` | Optional marker; a closing marker is also recognised. |
| First plain line | List title. A file can also start directly with tasks. |
| `---` | Starts a new list; its next plain line is its title. |
| `===Heading===` | Top-level section. |
| `==Heading==` | Subsection. |
| `=Heading=` | Third-level heading. |
| `[]` or `[ ]` | Incomplete task. |
| `[x]` or `[X]` | Completed task. |
| `-> []` | Depends on the previous task in the same heading context. Blank lines and comments do not interrupt that relationship. A new heading or list does. |
| `; *****;` | Five stars. Empty semicolon fields are allowed, including `;;; *****;`. |
| `; due DATE;` | Due date, displayed with overdue status. |
| `; notify DATE;` | Reminder time, preserved and displayed. **This version does not schedule OS notifications.** |
| `  > text` | Description of the task above it. Every `>` line directly under a task belongs to it; a lone `>` is a blank line in the description. |
| `# comment` | Full-line comment, preserved. |

Completing a parent makes its immediate children active. The `->` stays in the file, preserving the dependency. Unchecking the parent makes its incomplete children upcoming again. Already completed children remain completed. Upcoming tasks cannot be checked off until their parent is completed.

To do shows active and upcoming tasks; a ticked task slides away and is listed under Done. Long-press a task to select several and move them to another heading (or a new one), tick them off or delete them; subtasks written with `->` move with their parent. Children use compact indented rows under the parent. The document title and H1/H2/H3 headings render separately in source order. Tasks with parents in a different category stay under their own headings and display the parent name. Tap a task to edit its title, description, due time, reminder time and stars in a form. Swipe right to tick it off (or back), swipe left to delete it, with Undo; **Edit file** edits the complete document, including advanced syntax. The sidebar tree creates lists and headings without writing syntax manually.

## Explicit parent references

`{Title/1/1/1 | "Task title"} -> [] Child` searches the named list and heading path for the exact task title. This is the interpretation implemented for the scratch-pad example: the numbers identify heading positions, **not task positions**.

Section numbering starts at 1. Subsection counters reset at each section; third-level counters reset at each subsection. Use `Title/2` for the second top-level section, `Title/2/1` for its first subsection, or `Title` for unheaded tasks. The quoted title disambiguates tasks within that heading context. A reference without a quoted title works only when that context contains exactly one task.

Missing, ambiguous and circular parents are reported under “file notes” and remain upcoming. Use unique list and task names for explicit links. Renaming or moving referenced headings/tasks can break links; the app reports them rather than guessing. Stable IDs could be added later if reorganising becomes frequent.

## Dates and round trips

Use `YYYY-MM-DD HH:mm:ss`, an ISO date/time with a UTC offset, or a suffix such as `GMT+0`, `GMT-4`, or `GMT+5:30`. Dates without an offset use the device's local timezone. For consistent Windows/Android interpretation, include the offset.

Semicolons separate fields; they cannot currently appear inside a task title. Extra fields are preserved even when the app does not interpret them. Ordinary unrecognised text is preserved and reported as a file note. Checkbox edits replace only the task's brackets; they retain comments, Unicode, optional UTF-8 BOM, whitespace, unknown metadata, and line endings. Unchecking normalises the marker to `[]`.
