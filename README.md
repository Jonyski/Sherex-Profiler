# Sherex
#### A simple and minimalist [Love2D](https://love2d.org/) profiler

## Installation

Simply add the `sherex.lua` file to your project and import it

``` lua
sherex = require("sherex")
```

## Usage

The lib has a really small set of functions, so that your profiling code doesn't pollute your game code. The three main ones are:

``` lua
sherex.startMark("mark name")
sherex.startSubMark("submark name")
sherex.endMark("[sub]mark name")
```

- `startMark` creates a root-level mark in the profiler's tree (if it doesn't already exist) and then starts counting the CPU time until the matching `endMark`.
- `startSubMark` creates a mark as the child of the currently active mark (the last mark/submark created) and then also starts counting the CPU time until the matching `endMark`.
- `endMark` closes an open mark and calculates how much time has passed since the mark started. You can also call it as `endSubMark` if you want to be more explicit when closing a submark

To get the results of the entire profiling, you can then call the following function (in `love.quit()`, for example).

``` lua
sherex.dumpProffiling("optional_file_name.log")
```

This will make the result show up in your terminal like this:

<img width="728" height="414" alt="Screenshot 2026-12-15 03 42 58" src="https://github.com/user-attachments/assets/35ee2e90-6bd0-4e03-a2f7-9fb4b76308c2" />

And if you pass a file name to it, sherex will also write the tree to that file, so that you can `cat` it later. The three numbers in each of the tree nodes convey the following informations:

- The first number (withou label) is the average time the program spent on that mark considering every time it started and ended.
- The second number (with the `max` label) is how much time was spent inside that mark in the worst cycle.
- The third number (with the `scoped` label) is how much time was spent inside that mark and only that mark (so subtracting the time in it's submarks). This is the number that defines the final status (and color) of the mark, so that deep submarks don't poison it's parents and you can find the most specific problematic section more easily.

The last useful function is one that lets you define what your program considers good and bad performance.

``` lua
sherex.setThresholds(good, ok, bad, terrible)
```

Each parameter should be a number that represents in milliseconds what is the threshold for a mark to cross that stage.

- Marks between `ok` and `bad` ms should be a bit concerning, and will show up as a [WARN] in the summary
- Marks between `bad` and `terrible` ms should receive atention, and will show up as an [ERROR] in the summary
- Marks above `terrible` ms should NEVER EVER happen, and will show up as a [FATAL] in the summary

## Contributing

Feel free to open a PR to improve the tool or an Issue requesting some feature!
