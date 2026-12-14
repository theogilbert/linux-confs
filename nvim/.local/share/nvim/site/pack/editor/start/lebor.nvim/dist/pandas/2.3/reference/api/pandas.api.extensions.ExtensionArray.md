[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Extensions](../extensions.md) » pandas.api.extensions.ExtensionArray

# pandas.api.extensions.ExtensionArray

## `class pandas.api.extensions.ExtensionArray`

Abstract base class for custom 1-D array types.

pandas will recognize instances of this class as proper arrays with a custom type and will not attempt to coerce them to objects. They may be stored directly inside a `DataFrame` or `Series`.

**Attributes**

| [`dtype`](pandas.api.extensions.ExtensionArray.dtype.md#pandas.api.extensions.ExtensionArray.dtype) | An instance of ExtensionDtype. |
| --- | --- |
| [`nbytes`](pandas.api.extensions.ExtensionArray.nbytes.md#pandas.api.extensions.ExtensionArray.nbytes) | The number of bytes needed to store this object in memory. |
| [`ndim`](pandas.api.extensions.ExtensionArray.ndim.md#pandas.api.extensions.ExtensionArray.ndim) | Extension Arrays are only allowed to be 1-dimensional. |
| [`shape`](pandas.api.extensions.ExtensionArray.shape.md#pandas.api.extensions.ExtensionArray.shape) | Return a tuple of the array dimensions. |

**Methods**

| [`argsort`](pandas.api.extensions.ExtensionArray.argsort.md#pandas.api.extensions.ExtensionArray.argsort)(\*\[, ascending, kind, na_position\]) | Return the indices that would sort this array. |
| --- | --- |
| [`astype`](pandas.api.extensions.ExtensionArray.astype.md#pandas.api.extensions.ExtensionArray.astype)(dtype\[, copy\]) | Cast to a NumPy array or ExtensionArray with 'dtype'. |
| [`copy`](pandas.api.extensions.ExtensionArray.copy.md#pandas.api.extensions.ExtensionArray.copy)() | Return a copy of the array. |
| [`dropna`](pandas.api.extensions.ExtensionArray.dropna.md#pandas.api.extensions.ExtensionArray.dropna)() | Return ExtensionArray without NA values. |
| [`duplicated`](pandas.api.extensions.ExtensionArray.duplicated.md#pandas.api.extensions.ExtensionArray.duplicated)(\[keep\]) | Return boolean ndarray denoting duplicate values. |
| [`factorize`](pandas.api.extensions.ExtensionArray.factorize.md#pandas.api.extensions.ExtensionArray.factorize)(\[use_na_sentinel\]) | Encode the extension array as an enumerated type. |
| [`fillna`](pandas.api.extensions.ExtensionArray.fillna.md#pandas.api.extensions.ExtensionArray.fillna)(\[value, method, limit, copy\]) | Fill NA/NaN values using the specified method. |
| [`equals`](pandas.api.extensions.ExtensionArray.equals.md#pandas.api.extensions.ExtensionArray.equals)(other) | Return if another array is equivalent to this array. |
| [`insert`](pandas.api.extensions.ExtensionArray.insert.md#pandas.api.extensions.ExtensionArray.insert)(loc, item) | Insert an item at the given position. |
| [`interpolate`](pandas.api.extensions.ExtensionArray.interpolate.md#pandas.api.extensions.ExtensionArray.interpolate)(\*, method, axis, index, limit, ...) | See DataFrame.interpolate.\_\_doc\_\_. |
| [`isin`](pandas.api.extensions.ExtensionArray.isin.md#pandas.api.extensions.ExtensionArray.isin)(values) | Pointwise comparison for set containment in the given values. |
| [`isna`](pandas.api.extensions.ExtensionArray.isna.md#pandas.api.extensions.ExtensionArray.isna)() | A 1-D array indicating if each value is missing. |
| [`ravel`](pandas.api.extensions.ExtensionArray.ravel.md#pandas.api.extensions.ExtensionArray.ravel)(\[order\]) | Return a flattened view on this array. |
| [`repeat`](pandas.api.extensions.ExtensionArray.repeat.md#pandas.api.extensions.ExtensionArray.repeat)(repeats\[, axis\]) | Repeat elements of a ExtensionArray. |
| [`searchsorted`](pandas.api.extensions.ExtensionArray.searchsorted.md#pandas.api.extensions.ExtensionArray.searchsorted)(value\[, side, sorter\]) | Find indices where elements should be inserted to maintain order. |
| [`shift`](pandas.api.extensions.ExtensionArray.shift.md#pandas.api.extensions.ExtensionArray.shift)(\[periods, fill_value\]) | Shift values by desired number. |
| [`take`](pandas.api.extensions.ExtensionArray.take.md#pandas.api.extensions.ExtensionArray.take)(indices, \*\[, allow_fill, fill_value\]) | Take elements from an array. |
| [`tolist`](pandas.api.extensions.ExtensionArray.tolist.md#pandas.api.extensions.ExtensionArray.tolist)() | Return a list of the values. |
| [`unique`](pandas.api.extensions.ExtensionArray.unique.md#pandas.api.extensions.ExtensionArray.unique)() | Compute the ExtensionArray of unique values. |
| [`view`](pandas.api.extensions.ExtensionArray.view.md#pandas.api.extensions.ExtensionArray.view)(\[dtype\]) | Return a view on the array. |
| [`_accumulate`](pandas.api.extensions.ExtensionArray._accumulate.md#pandas.api.extensions.ExtensionArray._accumulate)(name, \*\[, skipna\]) | Return an ExtensionArray performing an accumulation operation. |
| [`_concat_same_type`](pandas.api.extensions.ExtensionArray._concat_same_type.md#pandas.api.extensions.ExtensionArray._concat_same_type)(to_concat) | Concatenate multiple array of this dtype. |
| [`_explode`](pandas.api.extensions.ExtensionArray._explode.md#pandas.api.extensions.ExtensionArray._explode)() | Transform each element of list-like to a row. |
| [`_formatter`](pandas.api.extensions.ExtensionArray._formatter.md#pandas.api.extensions.ExtensionArray._formatter)(\[boxed\]) | Formatting function for scalar values. |
| [`_from_factorized`](pandas.api.extensions.ExtensionArray._from_factorized.md#pandas.api.extensions.ExtensionArray._from_factorized)(values, original) | Reconstruct an ExtensionArray after factorization. |
| [`_from_sequence`](pandas.api.extensions.ExtensionArray._from_sequence.md#pandas.api.extensions.ExtensionArray._from_sequence)(scalars, \*\[, dtype, copy\]) | Construct a new ExtensionArray from a sequence of scalars. |
| [`_from_sequence_of_strings`](pandas.api.extensions.ExtensionArray._from_sequence_of_strings.md#pandas.api.extensions.ExtensionArray._from_sequence_of_strings)(strings, \*\[, ...\]) | Construct a new ExtensionArray from a sequence of strings. |
| [`_hash_pandas_object`](pandas.api.extensions.ExtensionArray._hash_pandas_object.md#pandas.api.extensions.ExtensionArray._hash_pandas_object)(\*, encoding, hash_key, ...) | Hook for hash_pandas_object. |
| [`_pad_or_backfill`](pandas.api.extensions.ExtensionArray._pad_or_backfill.md#pandas.api.extensions.ExtensionArray._pad_or_backfill)(\*, method\[, limit, ...\]) | Pad or backfill values, used by Series/DataFrame ffill and bfill. |
| [`_reduce`](pandas.api.extensions.ExtensionArray._reduce.md#pandas.api.extensions.ExtensionArray._reduce)(name, \*\[, skipna, keepdims\]) | Return a scalar result of performing the reduction operation. |
| [`_values_for_argsort`](pandas.api.extensions.ExtensionArray._values_for_argsort.md#pandas.api.extensions.ExtensionArray._values_for_argsort)() | Return values for sorting. |
| [`_values_for_factorize`](pandas.api.extensions.ExtensionArray._values_for_factorize.md#pandas.api.extensions.ExtensionArray._values_for_factorize)() | Return an array and missing value suitable for factorization. |

**Notes**

The interface includes the following abstract methods that must be implemented by subclasses:

- \_from_sequence
- \_from_factorized
- \_\_getitem\_\_
- \_\_len\_\_
- \_\_eq\_\_
- dtype
- nbytes
- isna
- take
- copy
- \_concat_same_type
- interpolate

A default repr displaying the type, (truncated) data, length, and dtype is provided. It can be customized or replaced by by overriding:

- \_\_repr\_\_ : A default repr for the ExtensionArray.
- \_formatter : Print scalars inside a Series or DataFrame.

Some methods require casting the ExtensionArray to an ndarray of Python objects with `self.astype(object)`, which may be expensive. When performance is a concern, we highly recommend overriding the following methods:

- fillna
- \_pad_or_backfill
- dropna
- unique
- factorize / \_values_for_factorize
- argsort, argmax, argmin / \_values_for_argsort
- searchsorted
- map

The remaining methods implemented on this class should be performant, as they only compose abstract methods. Still, a more efficient implementation may be available, and these methods can be overridden.

One can implement methods to handle array accumulations or reductions.

- \_accumulate
- \_reduce

One can implement methods to handle parsing from strings that will be used in methods such as `pandas.io.parsers.read_csv`.

- \_from_sequence_of_strings

This class does not inherit from ‘abc.ABCMeta’ for performance reasons. Methods and properties required by the interface raise `pandas.errors.AbstractMethodError` and no `register` method is provided for registering virtual subclasses.

ExtensionArrays are limited to 1 dimension.

They may be backed by none, one, or many NumPy arrays. For example, `pandas.Categorical` is an extension array backed by two arrays, one for codes and one for categories. An array of IPv6 address may be backed by a NumPy structured array with two fields, one for the lower 64 bits and one for the upper 64 bits. Or they may be backed by some other storage type, like Python lists. Pandas makes no assumptions on how the data are stored, just that it can be converted to a NumPy array. The ExtensionArray interface does not impose any rules on how this data is stored. However, currently, the backing data cannot be stored in attributes called `.values` or `._values` to ensure full compatibility with pandas internals. But other names as `.data`, `._data`, `._items`, … can be freely used.

If implementing NumPy’s `__array_ufunc__` interface, pandas expects that

1. You defer by returning `NotImplemented` when any Series are present in *inputs*. Pandas will extract the arrays and call the ufunc again.
2. You define a `_HANDLED_TYPES` tuple as an attribute on the class. Pandas inspect this to determine whether the ufunc is valid for the types present.

See [NumPy universal functions](https://pandas.pydata.org/pandas-docs/version/2.3/development/extending.html#extending-extension-ufunc) for more.

By default, ExtensionArrays are not hashable. Immutable subclasses may override this behavior.

**Examples**

Please see the following:

[pandas-dev/pandas](https://github.com/pandas-dev/pandas/blob/main/pandas/tests/extension/list/array.py)
