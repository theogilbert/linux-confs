[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.Micro.nanos

# pandas.tseries.offsets.Micro.nanos

## `Micro.nanos`

Return an integer of the total number of nanoseconds.

**Raises:**

**ValueError**

If the frequency is non-fixed.

**Examples**

```python
>>> pd.offsets.Hour(5).nanos
18000000000000
```
