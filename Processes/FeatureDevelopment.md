# How a feature gets made

This page is for anyone reading the repo. It describes the documents you will find here and roughly how a feature
comes about. It is a description, not a set of instructions.

## The documents

Each larger feature or change has a folder of its own, with numbered files:

```text
001 <FeatureName> - Specification.md
002 <FeatureName> - Implementation Plan.md
003 <FeatureName> - Post-Implementation Wash-Up.md
```

- **The specification** says what the feature does for the player, what was decided and why, what was ruled out, and
  how to tell that it works. It is the best place to start when you want to know why an addon behaves as it does.
- **The implementation plan** says how it was built: the parts it was split into, the files and methods involved, how
  saved settings were carried over, and how it was tested.
- **The wash-up** holds what came up afterwards: corrections, surprises and decisions made along the way. Not every
  feature has one.

Some folders hold more, such as an investigation or a review, with the next free number.

## Where to find them

- `AddOns/<Addon>/Current Plans` holds what is planned or being built.
- `AddOns/<Addon>/Archived Plans` holds what is finished. Those documents describe the addon at the time.
- The `Current Plans` folder at the top of this repo holds work that covers more than one addon.
- The layouts they start from are in [Templates](../Templates).

Older documents mention approvals, gates and a to-do list with IDs such as IC039. Those belong to an earlier way of
working. What they say about the code, and why it is the way it is, still helps.

## Roughly how it goes

An idea or a bug starts as an issue. A larger one gets a specification, then a plan that splits it into parts. The parts
are built and tested one by one, and the finished work is reviewed as a whole. Small fixes go without the documents.
Once a feature is finished its folder moves to `Archived Plans`, and it goes out with the addon's next
[release](Release.md).

The coding rules are in [AGENTS.md](../AGENTS.md).
