[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.to_frame

# pandas.Series.to_frame

## `Series.to_frame(name=<no_default>)`

Convert Series to DataFrame.

**Parameters:**

**name** : object, optional

The passed name should substitute for the series name (if it has one).

**Returns:**

**DataFrame**

DataFrame representation of Series.

**Examples**

```python
>>> s = pd.Series(["a", "b", "c"],
...               name="vals")
>>> s.to_frame()
  vals
0    a
1    b
2    c
```
