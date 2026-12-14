[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Testing

# Testing

## Assertion functions

| [`testing.assert_frame_equal`](api/pandas.testing.assert_frame_equal.md#pandas.testing.assert_frame_equal)(left, right\[, ...\]) | Check that left and right DataFrame are equal. |
| --- | --- |
| [`testing.assert_series_equal`](api/pandas.testing.assert_series_equal.md#pandas.testing.assert_series_equal)(left, right\[, ...\]) | Check that left and right Series are equal. |
| [`testing.assert_index_equal`](api/pandas.testing.assert_index_equal.md#pandas.testing.assert_index_equal)(left, right\[, ...\]) | Check that left and right Index are equal. |
| [`testing.assert_extension_array_equal`](api/pandas.testing.assert_extension_array_equal.md#pandas.testing.assert_extension_array_equal)(left, right) | Check that left and right ExtensionArrays are equal. |

## Exceptions and warnings

| [`errors.AbstractMethodError`](api/pandas.errors.AbstractMethodError.md#pandas.errors.AbstractMethodError)(class_instance\[, ...\]) | Raise this error instead of NotImplementedError for abstract methods. |
| --- | --- |
| [`errors.AttributeConflictWarning`](api/pandas.errors.AttributeConflictWarning.md#pandas.errors.AttributeConflictWarning) | Warning raised when index attributes conflict when using HDFStore. |
| [`errors.CategoricalConversionWarning`](api/pandas.errors.CategoricalConversionWarning.md#pandas.errors.CategoricalConversionWarning) | Warning is raised when reading a partial labeled Stata file using a iterator. |
| [`errors.ChainedAssignmentError`](api/pandas.errors.ChainedAssignmentError.md#pandas.errors.ChainedAssignmentError) | Warning raised when trying to set using chained assignment. |
| [`errors.ClosedFileError`](api/pandas.errors.ClosedFileError.md#pandas.errors.ClosedFileError) | Exception is raised when trying to perform an operation on a closed HDFStore file. |
| [`errors.CSSWarning`](api/pandas.errors.CSSWarning.md#pandas.errors.CSSWarning) | Warning is raised when converting css styling fails. |
| [`errors.DatabaseError`](api/pandas.errors.DatabaseError.md#pandas.errors.DatabaseError) | Error is raised when executing sql with bad syntax or sql that throws an error. |
| [`errors.DataError`](api/pandas.errors.DataError.md#pandas.errors.DataError) | Exceptionn raised when performing an operation on non-numerical data. |
| [`errors.DtypeWarning`](api/pandas.errors.DtypeWarning.md#pandas.errors.DtypeWarning) | Warning raised when reading different dtypes in a column from a file. |
| [`errors.DuplicateLabelError`](api/pandas.errors.DuplicateLabelError.md#pandas.errors.DuplicateLabelError) | Error raised when an operation would introduce duplicate labels. |
| [`errors.EmptyDataError`](api/pandas.errors.EmptyDataError.md#pandas.errors.EmptyDataError) | Exception raised in `pd.read_csv` when empty data or header is encountered. |
| [`errors.IncompatibilityWarning`](api/pandas.errors.IncompatibilityWarning.md#pandas.errors.IncompatibilityWarning) | Warning raised when trying to use where criteria on an incompatible HDF5 file. |
| [`errors.IndexingError`](api/pandas.errors.IndexingError.md#pandas.errors.IndexingError) | Exception is raised when trying to index and there is a mismatch in dimensions. |
| [`errors.InvalidColumnName`](api/pandas.errors.InvalidColumnName.md#pandas.errors.InvalidColumnName) | Warning raised by to_stata the column contains a non-valid stata name. |
| [`errors.InvalidComparison`](api/pandas.errors.InvalidComparison.md#pandas.errors.InvalidComparison) | Exception is raised by \_validate_comparison_value to indicate an invalid comparison. |
| [`errors.InvalidIndexError`](api/pandas.errors.InvalidIndexError.md#pandas.errors.InvalidIndexError) | Exception raised when attempting to use an invalid index key. |
| [`errors.InvalidVersion`](api/pandas.errors.InvalidVersion.md#pandas.errors.InvalidVersion) | An invalid version was found, users should refer to PEP 440. |
| [`errors.IntCastingNaNError`](api/pandas.errors.IntCastingNaNError.md#pandas.errors.IntCastingNaNError) | Exception raised when converting (`astype`) an array with NaN to an integer type. |
| [`errors.LossySetitemError`](api/pandas.errors.LossySetitemError.md#pandas.errors.LossySetitemError) | Raised when trying to do a \_\_setitem\_\_ on an np.ndarray that is not lossless. |
| [`errors.MergeError`](api/pandas.errors.MergeError.md#pandas.errors.MergeError) | Exception raised when merging data. |
| [`errors.NoBufferPresent`](api/pandas.errors.NoBufferPresent.md#pandas.errors.NoBufferPresent) | Exception is raised in \_get_data_buffer to signal that there is no requested buffer. |
| [`errors.NullFrequencyError`](api/pandas.errors.NullFrequencyError.md#pandas.errors.NullFrequencyError) | Exception raised when a `freq` cannot be null. |
| [`errors.NumbaUtilError`](api/pandas.errors.NumbaUtilError.md#pandas.errors.NumbaUtilError) | Error raised for unsupported Numba engine routines. |
| [`errors.NumExprClobberingError`](api/pandas.errors.NumExprClobberingError.md#pandas.errors.NumExprClobberingError) | Exception raised when trying to use a built-in numexpr name as a variable name. |
| [`errors.OptionError`](api/pandas.errors.OptionError.md#pandas.errors.OptionError) | Exception raised for pandas.options. |
| [`errors.OutOfBoundsDatetime`](api/pandas.errors.OutOfBoundsDatetime.md#pandas.errors.OutOfBoundsDatetime) | Raised when the datetime is outside the range that can be represented. |
| [`errors.OutOfBoundsTimedelta`](api/pandas.errors.OutOfBoundsTimedelta.md#pandas.errors.OutOfBoundsTimedelta) | Raised when encountering a timedelta value that cannot be represented. |
| [`errors.ParserError`](api/pandas.errors.ParserError.md#pandas.errors.ParserError) | Exception that is raised by an error encountered in parsing file contents. |
| [`errors.ParserWarning`](api/pandas.errors.ParserWarning.md#pandas.errors.ParserWarning) | Warning raised when reading a file that doesn't use the default 'c' parser. |
| [`errors.PerformanceWarning`](api/pandas.errors.PerformanceWarning.md#pandas.errors.PerformanceWarning) | Warning raised when there is a possible performance impact. |
| [`errors.PossibleDataLossError`](api/pandas.errors.PossibleDataLossError.md#pandas.errors.PossibleDataLossError) | Exception raised when trying to open a HDFStore file when already opened. |
| [`errors.PossiblePrecisionLoss`](api/pandas.errors.PossiblePrecisionLoss.md#pandas.errors.PossiblePrecisionLoss) | Warning raised by to_stata on a column with a value outside or equal to int64. |
| [`errors.PyperclipException`](api/pandas.errors.PyperclipException.md#pandas.errors.PyperclipException) | Exception raised when clipboard functionality is unsupported. |
| [`errors.PyperclipWindowsException`](api/pandas.errors.PyperclipWindowsException.md#pandas.errors.PyperclipWindowsException)(message) | Exception raised when clipboard functionality is unsupported by Windows. |
| [`errors.SettingWithCopyError`](api/pandas.errors.SettingWithCopyError.md#pandas.errors.SettingWithCopyError) | Exception raised when trying to set on a copied slice from a `DataFrame`. |
| [`errors.SettingWithCopyWarning`](api/pandas.errors.SettingWithCopyWarning.md#pandas.errors.SettingWithCopyWarning) | Warning raised when trying to set on a copied slice from a `DataFrame`. |
| [`errors.SpecificationError`](api/pandas.errors.SpecificationError.md#pandas.errors.SpecificationError) | Exception raised by `agg` when the functions are ill-specified. |
| [`errors.UndefinedVariableError`](api/pandas.errors.UndefinedVariableError.md#pandas.errors.UndefinedVariableError)(name\[, is_local\]) | Exception raised by `query` or `eval` when using an undefined variable name. |
| [`errors.UnsortedIndexError`](api/pandas.errors.UnsortedIndexError.md#pandas.errors.UnsortedIndexError) | Error raised when slicing a MultiIndex which has not been lexsorted. |
| [`errors.UnsupportedFunctionCall`](api/pandas.errors.UnsupportedFunctionCall.md#pandas.errors.UnsupportedFunctionCall) | Exception raised when attempting to call a unsupported numpy function. |
| [`errors.ValueLabelTypeMismatch`](api/pandas.errors.ValueLabelTypeMismatch.md#pandas.errors.ValueLabelTypeMismatch) | Warning raised by to_stata on a category column that contains non-string values. |

## Bug report function

| [`show_versions`](api/pandas.show_versions.md#pandas.show_versions)(\[as_json\]) | Provide useful information, important for bug reports. |
| --- | --- |

## Test suite runner

| [`test`](api/pandas.test.md#pandas.test)(\[extra_args, run_doctests\]) | Run the pandas test suite using pytest. |
| --- | --- |
