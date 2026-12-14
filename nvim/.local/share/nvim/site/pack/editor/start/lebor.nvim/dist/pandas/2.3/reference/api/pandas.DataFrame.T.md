[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.T

# pandas.DataFrame.T

## `property DataFrame.T`

The transpose of the DataFrame.

**Returns:**

**DataFrame**

The transposed DataFrame.

> **See also**
>
> **[`DataFrame.transpose`](pandas.DataFrame.transpose.md#pandas.DataFrame.transpose)**
>
> Transpose index and columns.

**Examples**

```python
>>> df = pd.DataFrame({'col1': [1, 2], 'col2': [3, 4]})
>>> df
   col1  col2
0     1     3
1     2     4
```

```python
>>> df.T
      0  1
col1  1  2
col2  3  4
```
