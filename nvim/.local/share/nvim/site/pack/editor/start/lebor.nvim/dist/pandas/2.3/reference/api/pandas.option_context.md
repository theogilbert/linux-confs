[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Options and settings](../options.md) » pandas.option_context

# pandas.option_context

## `class pandas.option_context(*args)`

Context manager to temporarily set options in the *with* statement context.

You need to invoke as `option_context(pat, val, [(pat, val), ...])`.

**Examples**

```python
>>> from pandas import option_context
>>> with option_context('display.max_rows', 10, 'display.max_columns', 5):
...     pass
```

**Methods**
