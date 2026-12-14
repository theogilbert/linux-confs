[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.now

# pandas.Timestamp.now

## `classmethod Timestamp.now(tz=None)`

Return new Timestamp object representing current time local to tz.

**Parameters:**

**tz** : str or timezone object, default None

Timezone to localize to.

**Examples**

```python
>>> pd.Timestamp.now()
Timestamp('2020-11-16 22:06:16.378782')
```

Analogous for `pd.NaT`:

```python
>>> pd.NaT.now()
NaT
```
