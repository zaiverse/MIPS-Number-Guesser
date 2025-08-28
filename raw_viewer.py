from PIL import Image
import numpy as np

width, height = 64, 64  # Replace with your actual dimensions
with open('output1.raw', 'rb') as f:
    # Read the data and convert it to a list of tuples (R, G, B)
    data = f.read()
    pixels = [data[i:i+3] for i in range(0, len(data), 3)]

# Convert the list of tuples to a NumPy array and reshape it
# Assumes that the image is in RGB format
np_pixels = np.array(pixels, dtype=np.uint8).reshape((height, width, 3))

# Create an Image object and show it
img = Image.fromarray(np_pixels, 'RGB')
img.show()