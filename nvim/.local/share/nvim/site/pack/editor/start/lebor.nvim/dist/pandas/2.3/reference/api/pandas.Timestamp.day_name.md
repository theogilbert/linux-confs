[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.day_name

# pandas.Timestamp.day_name

## `Timestamp.day_name(locale=None)`

Return the day name of the Timestamp with specified locale.

**Parameters:**

**locale** : str, default None (English locale)

Locale determining the language in which to return the day name.

**Returns:**

**str**

**Examples**

```python
>>> ts = pd.Timestamp('2020-03-14T15:32:52.192548651')
>>> ts.day_name()
'Saturday'
```

Analogous for `pd.NaT`:

```python
>>> pd.NaT.day_name()
nan
```
