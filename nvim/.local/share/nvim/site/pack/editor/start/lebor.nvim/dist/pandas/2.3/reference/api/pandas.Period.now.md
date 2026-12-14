[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Period.now

# pandas.Period.now

## `classmethod Period.now(freq)`

Return the period of now’s date.

**Parameters:**

**freq** : str, BaseOffset

Frequency to use for the returned period.

**Examples**

```python
>>> pd.Period.now('h')
Period('2023-06-12 11:00', 'h')
```
