import cv2 as cv
from matplotlib import pyplot as plt
import numpy as np
from scipy.ndimage import uniform_filter

def compute_disparity_sad(
    left: np.ndarray,
    right: np.ndarray,
    max_disparity: int = 64,
    block_size: int = 9,
) -> np.ndarray:
    """Compute a disparity map from rectified grayscale stereo images using SAD."""
    if left.shape != right.shape or left.ndim != 2:
        raise ValueError("left and right must be 2D arrays with identical shape.")
    if block_size % 2 == 0 or block_size < 1:
        raise ValueError("block_size must be a positive odd integer.")

    left_f = left.astype(np.float32)
    right_f = right.astype(np.float32)
    h, w = left_f.shape

    # Store SAD cost for each candidate disparity d in [0, max_disparity)
    cost_volume = np.full((max_disparity, h, w), np.inf, dtype=np.float32)
    area = float(block_size * block_size)

    for d in range(max_disparity):
        # Shift right image horizontally by d pixels (valid region: x >= d)
        shifted_right = np.zeros_like(right_f)
        if d == 0:
            shifted_right[:] = right_f
        else:
            shifted_right[:, d:] = right_f[:, :-d]

        abs_diff = np.abs(left_f - shifted_right)
        # Box sum = mean * area (avoids integer overflow and keeps scale consistent)
        sad = uniform_filter(abs_diff, size=block_size, mode="nearest") * area
        cost_volume[d] = sad

    # Winner-take-all disparity selection
    disparity = np.argmin(cost_volume, axis=0).astype(np.float32)

    # Mask border pixels that cannot support full disparity shifts
    disparity[:, :max_disparity] = 0.0
    return disparity

A_in = cv.imread("left.png",0)
B_in = cv.imread("right.png",0)
C_out = compute_disparity_sad(A_in, B_in)
plt.imshow(C_out, 'gray')
plt.show()

