---
name: category-conventions
description: Puts every page, menu item and action where users of this kind of product expect it, by reading how 3 to 5 established products of the same category lay out their navigation before you build or change it. Use it whenever you build a new app, dashboard or admin panel, add a page, change a sidebar or navigation, review where an existing app puts things, or decide where a feature lives ("taruh di mana", "menu apa aja", "halaman utamanya isi apa"), even when the request names only the feature. Use it with app-completeness (what each screen must do) and impeccable (how it looks).
---

# Category conventions

Agents place features by generic habit: keys and integrations under Settings, a stats overview
as the home page, the main action on a detail page. That habit fits some products and is wrong
for others. Typical misses:

- the booking calendar of a clinic app behind a dashboard of charts, when receptionists book
  all day;
- the thing users come to the product for (a key, a link, a code) filed under Settings;
- an approve button only inside a detail page, in an app where managers approve all day.

Users learn where things live from the other products of the same kind they already use. This
skill makes you learn that layout from real products of the same category before you decide
yours. It works for any category: you find the peers yourself every time.

## Step 1. Name the category by the user's main job

1. Write one line: who uses the product and what they come back to do. Example: "a clinic
   receptionist: book patients, check them in, see today's queue". Not "an admin dashboard".
   Take it from what the records are, in the request, the spec, the README or the data model:
   who creates each record, and which way goods or money flow (buying or selling, coming in
   or going out). Menu labels mislead: "Orders" can be sales or purchases. A wrong main job
   gives wrong peers and every later step goes wrong with it.
2. List the 3 to 5 top tasks, each with how often a user does it: every visit, weekly, or once
   at setup.
3. Name the deliverable, if the product has one: what the main job produces for the user to
   take somewhere else, such as an API key with its endpoint URL, a short link, a booking
   code, an invoice or an exported file. When the main job happens inside the product (a CRM,
   a chat app), its API keys and webhooks are plumbing, not the deliverable.

## Step 2. Find 3 to 5 peers

A peer is a product whose users come for the same main job. Looking alike, or being built with
the same stack, does not make a peer. Find the peers for this product yourself; do not reuse a
peer list from an example or from another project unless it has the same main job.

Look in this order, and stop once you have 3 to 5 peers:

1. **Open-source peers**: read their navigation in the source, not their README. List the files
   with `gh api "repos/<owner>/<repo>/git/trees/HEAD?recursive=1" --jq '.tree[].path'`, find the
   sidebar, nav or route config (`grep -i -E 'sidebar|nav|routes'`), and read the items in
   order plus what the root route renders. Without `gh`, read the same files through
   `https://api.github.com/repos/<owner>/<repo>/git/trees/HEAD?recursive=1` and
   `https://raw.githubusercontent.com/<owner>/<repo>/HEAD/<path>`.
2. **Official docs or a public demo** with screenshots of the logged-in app.
3. **Mobbin** (`search_screens`, `search_flows`; follow Mobbin's `search` skill) for consumer
   and SaaS products. Keep only results that are peers: a screen from another category shows
   that category's convention, not this one's.
4. **The user's own projects** of the same kind.

Note the source of every observation (file path, URL or Mobbin link). Never describe a product
from memory. When you know only a menu label and not what the page holds, write "label only".
If you find fewer than 3 peers, see "When peers are missing" below.

## Step 3. Write the convention table

One row per peer:

| Peer (source) | First screen shows | Top-level menu, in order | Where each top task lives | Its label |
|---|---|---|---|---|

Then mark the conventions:

- A **convention** is what most peers do, counted only over the peers whose cell for that
  point you read: 2 of 3, 3 of 4, or 3 of 5. "Not stated" and "label only" cells do not
  count, and fewer than 3 read peers make no convention: "1 of 1" and "2 of 2" are not one.
- What one peer does is an observation, not a convention, and it never makes a finding.
- When fewer than 3 peers could be read on the points that matter, use "When peers are
  missing" below instead of counting.
- Where peers split, write the split; you choose in step 4 and say why.

The table goes into your report or plan, with a source in every row. A peer named only in prose
does not count.

## Step 4. Decide the layout

Decide in this order; an earlier source wins over a later one:

1. **The user's request and the project's spec.** Peers decide only what these leave open.
2. **The conventions from step 3.** Follow them, with one exception that works in one
   direction only:
   - **Harder to reach than the peers** (a top task deeper, under Settings or another page,
     or out of the menu) needs the request or the spec behind it. "Users of this app rarely
     need it", "the request does not mention it" and "this app has fewer users, keys or items
     than the peers" are not reasons. A card or link on another page does not replace a menu
     item that most peers give the task.
   - **Easier to reach than the peers** (a top task on the first screen, or its own item
     where peers nest it) is allowed when step 1 shows the task is done on every visit.
   Either way, name the convention and the reason in one line to the user.
3. **Where the peers set no convention**, use these rules:
   - A task done on every visit gets its own top-level menu item, named after the task
     ("Bookings", "Approvals", "Inbox"), near the top. A page with another name ("Settings",
     "System", "More") does not count, even when the task sits on it.
   - The first screen serves the most frequent task, or links straight to it.
   - Settings holds what is set once or rarely. A top task never lives only in Settings.
   - Use the label most peers use; with no majority, the plainest one.

**The deliverable.** Unless the request or spec says otherwise, the deliverable from step 1
and its actions (create, copy, rotate, revoke) live together in one place named after it: its
own menu item, or the first screen when producing it is the main job. A copy card elsewhere is
a shortcut, not its home. It never lives only in Settings.

**Labels.** The words the request, the spec or the existing app already use stay. A peer label
replaces one only when the page holds the same thing (check what the peer's page contains, not
only its name) and the current word misleads its users. In a live app, a rename is the owner's
call: list it as a question, not as a change.

In an existing app, compare its current layout with the table and list every difference. Fix
the ones the task covers; name the rest in one line for the user.

## Step 5. Check what you built

Run these on the running app (with `app-completeness` step 3's browser pass). In a plan or a
read-only review, check the menu config and routes in the code instead, and say that you did:

- From the first screen, each every-visit task is one click away, through a menu item named
  after it.
- The deliverable can be created and copied in one place named after it.
- Menu order and labels match the decision in step 4.

Put this in the report, under the table:

```
Conventions
- Category: <main job in one line> (peers: <3 to 5 products>, sources in the table)
- Followed: <each convention and its count, e.g. "own menu item for X (4 of 5)">
- Departed: <convention, reason> or none
```

In a review of an existing app, "Followed" and "Departed" describe the app as it is now, and
each departure says whether the request or spec asks for it (then the fix is a spec change)
or not (then it is a finding).

## When peers are missing

For a new category, or when fewer than 3 peers can be found or read: say so, take the closest
category with the same main job, and decide with step 4 without its point 2. Mark the layout as
not checked against peers in the report.
