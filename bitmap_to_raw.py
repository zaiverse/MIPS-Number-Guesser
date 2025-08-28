import sys
from PIL import Image

def resize_and_convert_to_raw_grayscale(bmp_filename, output_filename):
    # Set the dimensions for the output image
    new_width, new_height = 64, 64  

    # Open the BMP file using PIL
    with Image.open(bmp_filename) as img:
        # Resize the image to the new dimensions, using NEAREST to avoid anti-aliasing
        resized_img = img.resize((new_width, new_height), Image.NEAREST)

        # Convert the image to grayscale
        gray_img = resized_img.convert('L')  # 'L' mode is for grayscale

        # Get the pixel data
        pixels = list(gray_img.getdata())

        # Pixels are already single bytes in grayscale, so convert directly to bytearray
        pixel_data = bytearray(pixels)
        
        # Create or overwrite the output file
        with open(output_filename, 'wb') as output_file:
            output_file.write(pixel_data)

if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("Usage: python script_name.py <input_bmp> <output_raw>")
        sys.exit(1)
    
    bmp_filename = sys.argv[1]
    output_filename = sys.argv[2]
    resize_and_convert_to_raw_grayscale(bmp_filename, output_filename)
