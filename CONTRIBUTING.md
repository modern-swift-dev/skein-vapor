# Contributing to SkeinVapor

Install the tools in the Mintfile with `mint bootstrap`, then run:

```sh
make format
make lint
make test
```

## Documentation

The guides are Markdown files in [Documentation/Site](Documentation/Site). The DocC catalog is in `Sources/SkeinVapor/SkeinVapor.docc`, and `swift package generate-documentation --target SkeinVapor` builds it. The [central documentation repository](https://github.com/modern-swift-dev/docs) builds both into the website. Its README explains how guides are organized and how to preview them. A change appears on the website after the next release of this package.

The README of this repository only introduces the package. Put everything else in a guide.

Run `make check-documentation-examples` after changing a page. It compiles the Swift samples of the README, the guides, and the DocC catalog against this checkout. CI runs the same check. The samples of a page form one module, so a sample can use the declarations of the other samples on its page. Put statements inside a function. Put `<!-- separate example -->` above a sample that starts over, and `<!-- not compiled: reason -->` above one that is not code to run. Samples with the title `Package.swift` are skipped.
