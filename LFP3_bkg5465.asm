.data
.align 4                  	# Align the buffer to a word boundary to avoid misaligned accesses
templateScores: .space 40   	# Space for 10 templates (10*4 bytes each)
.align 4 
templateBuffer: .space 40960  # 10 * 4096
promptImg: .asciiz "Enter path to bitmap image: "
openErrorMsg: .asciiz "Error opening file..\n"
readErrorMsg: .asciiz "Error reading file...\n"

debugBufferMsg: .asciiz "first byte of image buffer: "
debugTemplateMsg: .asciiz "first byte of template buffer as example: "

.align 4
templatePaths: .word number0Path, number1Path, number2Path, number3Path, number4Path, number5Path, number6Path, number7Path, number8Path, number9Path
number0Path: .asciiz "number0.raw"
number1Path: .asciiz "number1.raw"
number2Path: .asciiz "number2.raw"
number3Path: .asciiz "number3.raw"
number4Path: .asciiz "number4.raw"
number5Path: .asciiz "number5.raw"
number6Path: .asciiz "number6.raw"
number7Path: .asciiz "number7.raw"
number8Path: .asciiz "number8.raw"
number9Path: .asciiz "number9.raw"

numTemplates: .word 10       # The number of templates
filename: .asciiz "number1.raw"
buffer: .space 4096         # Buffer to store the image data
matchMsg: .asciiz "The closest match is: "
newline: .asciiz "\n"

.text
main:
	# Get raw file and store into memory
	jal ReadImage
	
	# Load templates
	jal LoadTemplates
	
	# Loop through templates and preform the matching
	li $s1, 0
	la $s2, templateScores
	
	_MatchingLoop:   
    
	jal MatchTemplate
	move $t1, $v0
	sw $t1, 0($s2)	# Store score at current index
	
	# Print the current score
    	move $a0, $t1       # Move the score to $a0
    	jal print_integer   # Call the print subroutine to display the score
	
	# Increment template index and more to next score in array
	addiu $s1, $s1, 1
	addiu $s2, $s2, 4
	
	lw $t0, numTemplates
	blt $s1, $t0, _MatchingLoop
	
	# Find best match
	jal FindBestMatch
	
	# Otherwise exit program
	li $v0, 10
	syscall
	


# Print integer: Expects integer in $a0
print_integer:
    	li $v0, 1        # System call code for printing integer
    	syscall          # Make system call which prints integer in $a0
    	li $v0, 4        # System call code for printing string (newline here)
    	la $a0, newline  # Load address of newline character
    	syscall          # Print newline
    	jr $ra           # Return from subroutine



# Procedure: ReadImage
# Description: Reads bitmap image into memory address
# Parameters: none
ReadImage:
	
	# Open the file
	la $a0, filename
	li $a1, 0		# Mode 0 for reading
	li $v0, 13		# Syscall for open file
	syscall
	move $s0, $v0		# File descriptor
	
	# Check for valid file descriptor
	bltz $s0, _HandleOpenError
	
	# Read the file into the buffer
	li $v0, 14		# Syscall read from file
	move $a0, $s0
	la $a1, buffer		# Pointer to buffer
	li $a2, 4096		# Number of bytes to read
	syscall
	
	# Check if file read successfully
	li $t1, 4096
	bne $v0, $t1, _HandleReadError
	
	# Close the file
	li $v0, 16
	move $a0, $s0
	syscall
	
	j _EndReading
	
	_HandleOpenError:
	li $v0, 4
	la $a0, openErrorMsg
	syscall
	j _EndReading
	
	_HandleReadError:
	li $v0, 4
	la $a0, readErrorMsg
	syscall
    
	_EndReading:
	
    	jr $ra
  
   
     
# Procedure: LoadTemplates
# Description: This procedure is responsible for loading image template data from files into a contiguous memory area. 
#              It iterates over an array of file paths, opens each file, reads the content into a specific segment 
#              of the template buffer, and handles file open or read errors.
# Parameters: 
#    - templatePaths (global): Pointer to an array of strings, each containing the path to a template file.
#    - numTemplates (global): Integer indicating the number of templates to load.
#    - templateBuffer (global): Pointer to the start of the buffer where templates are to be loaded.
LoadTemplates:
 	la $t0, templatePaths       # Load the address of the first template path
    	li $t1, 0                   # Template index
    	lw $t3, numTemplates        # Load the number of templates
    	la $a1, templateBuffer      # Load the base address of templateBuffer

	_LoadNextTemplate:
    	lw $a0, 0($t0)              # Load the current template path
    	li $v0, 13                  # Syscall code for opening a file
    	li $a1, 0                   # File open mode (read-only)
    	syscall                     # Open file
    	move $s1, $v0               # Store file descriptor

    	# Check for valid file descriptor
    	bltz $s1, _HandleOpenErrorTemplates

    	li $t2, 4096                # Size per template
    	mul $t2, $t2, $t1           # Calculate offset = index * size
    	la $a1, templateBuffer      # Reload base address of templateBuffer
    	add $a1, $a1, $t2           # Adjust $a1 to point to the correct position in templateBuffer

    	# Set up for reading into the buffer
    	li $v0, 14                  # Syscall code for reading a file
    	move $a0, $s1               # Set file descriptor
    	li $a2, 4096                # Amount of data to read
    	syscall                     # Read file into buffer

    	# Check if file read successfully
    	li $t2, 4096
    	bne $v0, $t2, _HandleReadErrorTemplates

    	# Close the file
    	li $v0, 16
    	move $a0, $s1
    	syscall

    	# Prepare for next template
    	addiu $t0, $t0, 4           # Move to next template path
    	addiu $t1, $t1, 1           # Increment template index
    	blt $t1, $t3, _LoadNextTemplate  # Continue if more templates

    	j _ExitLoadingTemplates

	_HandleOpenErrorTemplates:
    	li $v0, 4
    	la $a0, openErrorMsg
    	syscall
    	j _ExitLoadingTemplates

	_HandleReadErrorTemplates:
    	li $v0, 4
    	la $a0, readErrorMsg
    	syscall

	_ExitLoadingTemplates:
    	jr $ra

      
                  
# Procedure: MatchTemplate
# Description: Computes the Sum of Absolute Differences (SAD) between a provided image buffer and a template buffer. 
#              This is typically used to determine how similar a section of the image is to a template, a common operation 
#              in image processing applications such as pattern recognition and motion detection.
# Parameters:
#    - $a0: Address of the image buffer against which the template is to be matched.
#    - $a1: Address of the template buffer containing the template data.
#    - $s1: Index indicating which template to use (used to calculate offset within a larger buffer if needed).  
MatchTemplate:
	la $t5, buffer             # Pointer to image buffer
    	la $t6, templateBuffer     # Pointer to template buffer
    	li $t2, 4096                      # Size per template
    	mul $t2, $t2, $s1                 # Offset = index * size
    	add $t6, $t6, $t2                 # Adjust $t6 to point to the correct template

	li $t7, 4096                      # Byte count for the image size
    	li $t4, 0                         # Initialize SAD score


    	# Label corrected with colon
    	_SADLoop:
    	
        lb $t8, 0($t5)         # Load byte from image buffer
        lb $t9, 0($t6)         # Load byte from template buffer
        
        # Compute the absolute difference
        subu $t0, $t8, $t9     # Subtract template byte from image byte
        slt $t1, $t0, $zero    # Check if difference is negative
        beqz $t1, _AddScore    # If not negative, skip negation
        subu $t0, $zero, $t0   # Negate the result to make it positive

    	_AddScore:
        addu $t4, $t4, $t0     # Add the absolute difference to the SAD score

        addiu $t5, $t5, 1      # Increment image buffer pointer
        addiu $t6, $t6, 1      # Increment template buffer pointer
        addiu $t7, $t7, -1     # Decrement byte count
        bnez $t7, _SADLoop      # Continue until all bytes are compared

    	move $v0, $t4              # Move SAD score to return register
    	jr $ra                     # Return from the procedure



# Procedure: FindBestMatch
# Description: Identifies which template out of a set of templates best matches a given section of an image by finding 
#              the template with the minimum SAD score. This procedure assumes that all SAD scores are computed and 
#              stored in a specific array prior to calling this function.
# Parameters:
#    - templateScores (global): Pointer to an array containing the SAD scores for each template.
#    - numTemplates (global, used implicitly): Number of scores in the templateScores array, used to control loop iterations.
#    - templatePaths (global): Pointer to an array of template file paths used to retrieve names for reporting.                           
FindBestMatch:
	li $v0, 4
    	la $a0, matchMsg
    	syscall                  # Print the initial part of the message
    
    	# Initialize to search for minimum score
    	li $s1, 0                # Index counter
    	la $s2, templateScores   # Point to the start of scores
    	li $t2, 0x7FFFFFFF       # Start with a very large number for minimum comparison
    	li $t3, -1               # Best index starts as -1 (undefined)

    	# Loop to find the minimum score and its index
    	_FindLoop:
        lw $t0, 0($s2)       # Load current score
        slt $t1, $t0, $t2    # If current score ($t0) is less than current min score ($t2), set $t1 = 1
        beqz $t1, _Next       # If not smaller, skip to next
        move $t2, $t0        # Update minimum score
        move $t3, $s1        # Update index of minimum score

    	_Next:
        addiu $s1, $s1, 1    # Increment index
        addiu $s2, $s2, 4    # Move to the next score in the array
        li $t0, 10           # Number of templates
        blt $s1, $t0, _FindLoop # Repeat if there are more scores

    	# Print the best matching template name
    	la $t0, templatePaths   # Start of the template paths
    	sll $t1, $t3, 2         # Scale the index by 4 (since each entry in templatePaths is a word)
    	add $t0, $t0, $t1       # Get the address of the best match template path
    	lw $a0, 0($t0)          # Load the address of the template name
    	li $v0, 4
    	syscall                 # Print the template name

    	# Print a newline character
    	la $a0, newline
    	syscall

    	# Print another newline character
    	la $a0, newline
    	syscall

    	jr $ra                  # Return from the procedure
                                                                                                                

	
