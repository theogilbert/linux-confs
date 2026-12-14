[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [pandas arrays, scalars, and data types](../arrays.md) » pandas.Timestamp.unit

# pandas.Timestamp.unit

## `Timestamp.unit`

The abbreviation associated with self.\_creso.

**Examples**

```python
>>> pd.Timestamp("2020-01-01 12:34:56").unit
's'
```

```python
>>> pd.Timestamp("2020-01-01 12:34:56.123").unit
'ms'
```

```python
>>> pd.Timestamp("2020-01-01 12:34:56.123456").unit
'us'
```

```python
>>> pd.Timestamp("2020-01-01 12:34:56.123456789").unit
'ns'
```
