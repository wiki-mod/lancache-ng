## Prefer putting braces around variable references even when not strictly required.

### Optional - `require-variable-braces`

This is an [[optional]] rule, which means that it has a special "long name" and is not enabled by default. See the [[optional]] page for more details. In short, you have to enable it with the long name instead of the "SC" code like you would with a normal rule:

#### `.shellcheckrc`

```
enable=require-variable-braces # SC2250
```

## Problematic code:

```shell
partial_path='example'

curl "http://example.com/$partial_path_version/explain.html"
```

## Correct code:

```shell
partial_path='example'

curl "http://example.com/${partial_path}_version/explain.html"
```

## Rationale:

If a variable gets called, and there is a string that gets appended to the variable that could get misinterpreted as possibly part of the name of the variable. Then it will not call the right variable.

## Related resources:
- [StackOverflow: How do we separate variables from letters in shell scripting](https://stackoverflow.com/questions/18320133/how-do-we-separate-variables-from-letters-in-shell-scripting)