[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » pandas.RangeIndex

# pandas.RangeIndex

## `class pandas.RangeIndex(start=None, stop=None, step=None, dtype=None, copy=False, name=None)`

Immutable Index implementing a monotonic integer range.

RangeIndex is a memory-saving special case of an Index limited to representing monotonic ranges with a 64-bit dtype. Using RangeIndex may in some instances improve computing speed.

This is the default index type used by DataFrame and Series when no explicit index is provided by the user.

**Parameters:**

**start** : int (default: 0), range, or other RangeIndex instance

If int and “stop” is not given, interpreted as “stop” instead.

**stop** : int (default: 0)

**step** : int (default: 1)

**dtype** : np.int64

Unused, accepted for homogeneity with other index types.

**copy** : bool, default False

Unused, accepted for homogeneity with other index types.

**name** : object, optional

Name to be stored in the index.

**Attributes**

| [`start`](pandas.RangeIndex.start.md#pandas.RangeIndex.start) | The value of the *start* parameter (`0` if this was not supplied). |
| --- | --- |
| [`stop`](pandas.RangeIndex.stop.md#pandas.RangeIndex.stop) | The value of the *stop* parameter. |
| [`step`](pandas.RangeIndex.step.md#pandas.RangeIndex.step) | The value of the *step* parameter (`1` if this was not supplied). |

**Methods**

| [`from_range`](pandas.RangeIndex.from_range.md#pandas.RangeIndex.from_range)(data\[, name, dtype\]) | Create [`pandas.RangeIndex`](#pandas.RangeIndex) from a `range` object. |
| --- | --- |

> **See also**
>
> **[`Index`](pandas.Index.md#pandas.Index)**
>
> The base pandas Index type.

**Examples**

```python
>>> list(pd.RangeIndex(5))
[0, 1, 2, 3, 4]
```

```python
>>> list(pd.RangeIndex(-2, 4))
[-2, -1, 0, 1, 2, 3]
```

```python
>>> list(pd.RangeIndex(0, 10, 2))
[0, 2, 4, 6, 8]
```

```python
>>> list(pd.RangeIndex(2, -10, -3))
[2, -1, -4, -7]
```

```python
>>> list(pd.RangeIndex(0))
[]
```

```python
>>> list(pd.RangeIndex(1, 0))
[]
```
