# Design preferences: instructions for an AI agent

You are designing or changing an interface for me. Read this before you draw or code anything.

When sources disagree, follow the first that applies: what I say in the current conversation, the project's own design document, then this file.

## Always

These apply to every project.

1. **No monospace fonts.** Not for labels, numbers, dates, tags or metadata. If digits must line up, use tabular figures in the normal typeface.
2. **No all-caps text.** Use sentence case, without wide letter spacing. All-caps monospace labels are the worst case.
3. **No breadcrumbs.** No path trails, file names or file paths as decoration (`kronoblok.json` under a title, `~ / blog / post`). Show a location only where I need it to act, such as choosing where to save.
4. **Things explain themselves.** I should know what a control does by looking at it. If a screen needs a hint, subtitle or instruction to make sense, change the control instead of adding the text.
5. **Be consistent.** The same kind of thing looks and behaves the same on every screen. If the style becomes flat, every dialog, menu and block becomes flat too.

## Making things explain themselves

- Use an icon people already know: a house for home, a plus for add. Add colour where it helps tell actions apart.
- Give every icon-only button an accessible name and a tooltip.
- Use short, ordinary words for labels. A screen's title is the name of the thing it shows.
- Leave out taglines, helper sentences, counts nobody asked for and text describing the interface.
- Keep text that reports something I need: an error and how to fix it, what a long task is doing, what is about to be deleted.
- Remove controls that duplicate another action. If tapping a task edits it, it needs no pencil icon.

## Controls and behaviour

- **Prefer direct controls to drop-downs.** Tap or slide across stars to rate, chips for a tag or status, a few presets plus a slider for an interval.
- **Keep navigation in one place.** In my app suite, Home is a house icon in the top-right corner of every app, and secondary items sit in a menu at the top right.
- **Offer the shortcuts the platform leads people to expect.** On phones: swipe, long-press to select several. On desktop: right-click menus, keyboard shortcuts, drag, and Open wherever there is Save.
- **Prevent accidental edits.** In dense desktop tables, one click selects and a double-click edits.
- **For professional tools, study the established ones first** and match their behaviour. For video and subtitles, that means Premiere Pro and Aegisub.
- **Show state where I'm working.** Outline the panel in use, and only that one. Mark a start point as soon as I set it.
- **Animation should show what happened.** A finished task pops, slides away, and the next one moves up. Nothing may spill outside its container.

## Layout and hierarchy

- Make differences in level obvious. Group heading, item title and type label need clearly different sizes or weights, not one step apart.
- Make main tabs and buttons substantial. Thin ones look unfinished. Small marks, such as a tick circle, should stay small.
- Use empty space on purpose. If one side of a row is empty, consider moving something useful there, such as a rating.
- Give the most room to what the work depends on. In an audio editor, that is the spectrogram, not the video.
- Columns that do different jobs should look different, even if both hold plain text. Don't emphasise the less important one.
- Check alignment, overflow and stray margins on every screen, at phone and desktop widths. I notice these.
- Keep long text in a narrow column, with any background texture faint enough not to interfere with reading.

## Type and colour

- Use one clean sans-serif family for an interface, and get hierarchy from size and weight. Long-form reading may use a serif.
- Check that the font covers Chinese and Japanese if the content needs it.
- Lilac and violet are the colours I return to. Muted, soft palettes suit my everyday apps.
- Use a clean, creamy or very pale background, not beige.
- Use few colours, each with a fixed meaning. Keep the strongest accent for the main action.
- Don't tint data with the theme. A spectrogram or chart needs the colours that make it easiest to read.
- If there is a dark mode, include a visible switch.

## Avoiding the AI look

I am an amateur designer and I notice generic generated design.

- Avoid the beige paper, rust border, monospace label and numbered-ID look. I used it on my own site and now think it looks like AI slop.
- Avoid glossy, plasticky controls.
- Don't over-style. An interface where every button is custom and perfectly matched can feel artificial. Use normal platform controls where they do the job, and save custom work for the parts that matter.
- Don't invent decoration that pretends to be information: fake status lines, system messages, random foreign-language text, filler content.

## What changes from project to project

Don't copy one project's look into another. These are examples, not defaults.

| Project | Look |
| --- | --- |
| Calico, everyday phone tools | Round and soft. Pale lilac and deep violet (Lavender Haze), white cards, pill buttons, Nunito. Checklists as plain as Google Keep. |
| Subtitler, desktop editor | Swiss-influenced, compact and mostly flat. Violet for structure, orange for the main action, aqua for clips, no blue. Segoe UI, small corners. |
| Intermission, phone blocker | Near-black with white light as the only motif: open light means apps are open, a line means closed. Inter, very little text. |

Corner radius, density, light or dark, and palette are therefore open questions in a new project. The rules under "Always" are not.

## Working with me

1. Look at the existing screens and any design document first.
2. For a new look, show me a rendered mock-up, or a few distinct options, before building it. I decide better from pictures than descriptions.
3. When I ask for a visual change, change only the visuals. Leave wording, data and features alone.
4. My feedback is often dictated and loosely worded. Fix the underlying problem everywhere it occurs, not only in the place I named.
5. Look at the rendered result yourself before saying it is done.

## Check before you hand it over

- [ ] No monospace, no all-caps, no breadcrumbs or stray file names
- [ ] Every control makes sense with the helper text removed
- [ ] No drop-down where a direct control would work
- [ ] Same component, same look and behaviour, on every screen
- [ ] Heading, title and label levels are easy to tell apart
- [ ] Nothing overflows or is misaligned, on phone or desktop
- [ ] Nothing decorative is posing as information
