receipt_no ='45'
date='10-Nov-2025'
cashier= 'alice smith'
print("="*30)
print(f"""{"cash receipt".center(30).upper()}
{"Receipt No:".center(15)} RCP-{receipt_no.zfill(4)}
{"Date:".center(15)} {date}
{"Cashier:".center(15)} {cashier.title()}""")
print("="*30)


ticket_no= '12007'
movie = 'inception'
seat = 'f=12'
show_time = '07:30 PM'
print("*"*30)
print(f"""{"movie ticket".center(30).upper()}
{"Ticket:".center(15)} TKT-{ticket_no}
{"Movie:".center(15)} {movie.title()}
{"Seat".center(15)} {seat.upper()}
{"Time:".center(15)} {show_time}""")
print("*"*30)

name = 'python programming'
print(name[-18::4])

print(name[:10:-1])


name='ram'
result=name.replace('r','R')
print(f"Modfied value: {result}")

password = 'ram'
password_len= len(password)
print(password_len)

name='ram'
result=name.replace('r','R').replace('m','R')
print(f"Modfied value: {result}")


#make trans dosent modify it gives skey value
name='ram'
result=name.maketrans('r','R')
print(f"Modfied value: {result}")

name='ram'
result=name.maketrans('rm','RR')
print(f"Modfied value: {result}")


#strip removes empty empty spaces in left and right and use lstrip to remove only in right and rstrip to do in right
username='          ram@gmail.com       '
result=username.strip()
print(result)

#split matra hanyo vanne split huncha and if we add join it joins to gether ani if we need to put some thing in the middle we can do it as bellow like @ hanera @ output ma aucha
username='puthon programming'
result=username.split()
print('@'.join(result))

phone_number='+9779842223691'
result=phone_number.startswith('+977')
print(result)

#
image='samul.jpg'
result=image.find('.jpg')
print(result)


image='samul.jpg'
result=image.index('.jpg')
print(result)




domain_name='ram123@gmail.com'
print(domain_name[6:])

name='    Bal Ram Thapa    '.lower()
result=name.split()
print('_'.join(result))

password=input('Enter your password: ).lower()
result=password.maketrans('aei0s','@3i0$')
translation=password.translate(result)+"0##9"
print(translation)

email=input('Enter your email address: ').lower()
result=email.split('@')[0]        # get the part before @
result=result.replace('.', '')    # remove all dots
print(result)