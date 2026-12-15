// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.20;

/// @notice please read carefully unchecked comments, there are some requirements tht must be met in order to not
/// over/under flow
/// @dev Rounding error policy.
/// We're always rounding down by using build-in solidity way for division.
///
/// During normalization we're executing division by `_normalizationDivider` (unless there is multiplicator)
/// and `_secondPrice` (in case second price exist). You can expect rounding errors to be in exclusive range of (0, 1)
/// when doing division. What does it means? This means, that you can be short by up to 1 wei on result.
/// eg. when normalising 12_345 (value with 3 decimals) to 2 decimals representation you lose last digit and end result
/// will be 12_34.
/// What are consequences for protocol?
/// Eg. if 987 of tokens A is worth 12.34 tokens B (after normalization), by losing 0.005 we made tokens A worth a bit
/// more than they really are. If we would round up, then tokens A would be a bit less expensive.
/// Keep in mind we are talking tiny values. There is no argument that can tell which approach is correct.
/// Considering that prices themselves are changing constantly (if you think about it, they are just random numbers
/// close to previous value) and even TWAP price can be manipulated up to some level, if we compare this to rounding
/// error, the rounding error has no meaning at all.
/// Most important part is: how are we using prices in Silo and how rounding error affects the system?
/// We're using prices to calculate LTV. We're deciding how much of token you can borrow but once you borrow you need to
/// repay that amount (plus interest). Price of the token has no influence on how much you repay.
/// Price change by 1 wei can also trigger liquidation, but it will be like switching from eg. 9,99999999999% => 10%.
/// Summing up, rounding error can affect:
/// - max amount of tokens one can borrow
/// - when liquidation happen
/// nn both cases we are talking about 1 wei of difference and this really does not matter to the protocol.
/// It cannot make user to repay less than he borrow and it cannot affect any other operations like deposit,
/// withdraw in a way, that you get less/more tokens.
/// That said, choosing rounding policy is arbitrary decision and our decision is to use default rounding down.
library OracleNormalization {
    error Overflow();
    /// @dev Reverted when the decimal scale is outside the supported range.
    /// Legacy range is `baseDecimals + priceDecimals <= 36`, which keeps `(36, 0)` and `(0, 36)`.
    /// Also accepted: base decimals <= 18 and price decimals <= 36 (`18 + 36`).
    /// At `priceDecimals == 36` the raw price must still fit in `uint128`, so the maximum quotable
    /// value is `type(uint128).max / 1e36` ≈ 340. Above that, `quote` reverts.
    error NormalizationScaleTooLarge();

    /// @notice Derives `normalizePrice` divider/multiplier from base-token decimals and raw price decimals 
    /// so the quote uses 18 decimals.
    /// @param _baseDecimals ERC20 decimals of the base token. Callers that price a token cap this at 18.
    /// Pairs with `_baseDecimals > 18` stay valid only while `baseDecimals + priceDecimals <= 36`.
    /// @param _priceDecimals decimals of the uint256 returned by the external price method. Maximum is 36
    /// when `_baseDecimals <= 18`. At 36 the maximum quotable value is ≈ 340 (`uint128.max / 1e36`).
    /// @return normalizationDivider used when `_normalizationMultiplier == 0` (divide path).
    /// @return normalizationMultiplier used when non-zero (multiply path); both are never non-zero at once.
    function calculateNormalizationData(uint8 _baseDecimals, uint8 _priceDecimals)
        internal
        pure
        returns (uint256 normalizationDivider, uint256 normalizationMultiplier)
    {
        uint256 sum = uint256(_baseDecimals) + uint256(_priceDecimals);
        // Legacy pairs with `sum <= 36` stay valid, including `(36, 0)` and `(0, 36)`.
        // `18 + 36` is the extra range. Its divider is `10 ** 36`, which fits in uint256
        // (`10 ** 77` is the largest power of ten that does).
        // `normalizePrice` multiplies two uint128 values. `(2^128 - 1)^2 < 2^256`, so that
        // product cannot overflow. A larger divider only shrinks the quotient.
        bool legacyScale = sum <= 36;
        bool extendedScale = _baseDecimals <= 18 && _priceDecimals <= 36;
        require(legacyScale || extendedScale, NormalizationScaleTooLarge());

        if (sum > 18) {
            normalizationDivider = 10 ** (sum - 18);
        } else {
            normalizationMultiplier = 10 ** (18 - sum);
        }
    }

    /// @notice if you call normalizePrice directly you can create overflow
    /// @param _baseAmount amount of base token (can not be higher than uint128!)
    /// @param _assetPrice price returned by oracle (can not be higher than uint128!)
    /// @param _normalizationDivider constant that allows to translate output price to expected decimals
    /// @param _normalizationMultiplier constant that allows to translate output price to expected decimals
    /// @return assetPrice uint256 18 decimals price
    function normalizePrice(
        uint256 _baseAmount,
        uint256 _assetPrice,
        uint256 _normalizationDivider,
        uint256 _normalizationMultiplier
    )
        internal
        pure
        returns (uint256 assetPrice)
    {
        if (_normalizationMultiplier == 0) {
            // `_baseAmount * _assetPrice` is safe because we multiply uint128 * uint128
            // - _baseAmount is checked in `_quote`
            // - _assetPrice is uint128
            // div is safe
            unchecked { return _baseAmount * _assetPrice / _normalizationDivider; }
        }

        uint256 mul;
        // this is save, check explanation above
        unchecked { mul = _baseAmount * _assetPrice; }

        return mul * _normalizationMultiplier;
    }

    /// @notice if you call normalizePrice directly you can create overflow
    /// @param _baseAmount amount of base token (can not be higher than uint128!)
    /// @param _assetPrice price returned by oracle (can not be higher than uint128!)
    /// @param _secondPrice price of quote token denominated in same token as _assetPrice
    /// (can not be higher than uint128!)
    /// @param _normalizationDivider constant that allows to translate output price to expected decimals
    /// @param _normalizationMultiplier constant that allows to translate output price to expected decimals
    /// @param _invertSecondPrice if TRUE we have to 1/secondPrice
    /// @return assetPrice uint256 18 decimals price
    function normalizePrices(
        uint256 _baseAmount,
        uint256 _assetPrice,
        uint256 _secondPrice,
        uint256 _normalizationDivider,
        uint256 _normalizationMultiplier,
        bool _invertSecondPrice
    )
        internal
        pure
        returns (uint256 assetPrice)
    {
        // `_baseAmount * _assetPrice` is safe because we multiply uint128 * uint128
        // - _baseAmount is checked in `_quote`, that checks covers `*1e8`, so we sure it is up to uint128
        // - _assetPrice is uint128
        // however if you call normalizePrice directly (because it is open method) you can create overflow
        unchecked { assetPrice = _baseAmount * _assetPrice; }

        if (_normalizationMultiplier == 0) {
            assetPrice = _invertSecondPrice ? assetPrice / _secondPrice : assetPrice * _secondPrice;
            // div is safe
            unchecked {    assetPrice = assetPrice / _normalizationDivider; }
            return assetPrice;
        }

        assetPrice = assetPrice * _normalizationMultiplier;
        return _invertSecondPrice ? assetPrice / _secondPrice : assetPrice * _secondPrice;
    }
}
